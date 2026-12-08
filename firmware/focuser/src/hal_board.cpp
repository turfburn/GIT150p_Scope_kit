#include "hal_board.h"
#include <WiFi.h>
#include <Wire.h>
#include <esp_sleep.h>
#include <stdarg.h>
#include "hal/usb_serial_jtag_ll.h"
#include "config.h"
#include "diag.h"

using namespace pins;

void log_begin() {
  Serial.begin(115200);        // native USB-Serial/JTAG (U1: schematic says native)
  Serial.setTxTimeoutMs(0);    // never stall when no host is attached
  Serial0.begin(115200);       // UART0 on P1 TX/RX, spare debug path
}

static bool g_log_usb = true;
void log_usb(bool on) { g_log_usb = on; }
// Bench 2026-12-07 (first Moonlite flash): ~1 in 7 short replies sat in HWCDC's TX ring buffer until the NEXT write,
// because the core's TX-empty interrupt was left disabled. A driver that sends one query and waits then times out
// (and its next read gets the stale reply). Serial.flush() is no cure: with the 0 ms TX timeout it marks the port
// disconnected and discards the buffer. So for a short while after each reply, re-arm what HWCDC::write() arms:
// flush the FIFO and enable IN_EMPTY. The ISR sends anything queued and disables the interrupt again when empty.
static uint32_t g_kick_until = 0;
static void usb_kick() {
  usb_serial_jtag_ll_txfifo_flush();
  usb_serial_jtag_ll_ena_intr_mask(USB_SERIAL_JTAG_INTR_SERIAL_IN_EMPTY);
}
void usb_write(const char *s) {
  Serial.write((const uint8_t *)s, strlen(s));
  usb_kick();
  g_kick_until = millis() + cfg::USB_KICK_MS;
  if (!g_kick_until) g_kick_until = 1;
}
void usb_poll() {
  if (!g_kick_until) return;
  if ((int32_t)(g_kick_until - millis()) > 0) usb_kick();
  else g_kick_until = 0;
}

void logf(const char *fmt, ...) {
  char buf[256];
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(buf, sizeof buf, fmt, ap);
  va_end(ap);
  // Never block on USB. On the real board (2026-11-17) Serial.print stalled the whole loop whenever USB was
  // plugged in but nothing on the laptop was reading (TX buffer full; setTxTimeoutMs(0) did not prevent it).
  // Drop the line instead if it doesn't fit.
  size_t n = strlen(buf);
  if (g_log_usb && (size_t)Serial.availableForWrite() >= n) Serial.write((const uint8_t *)buf, n);
  Serial0.print(buf);
}

// ---------- display ----------
static Arduino_DataBus *bus = new Arduino_ESP32QSPI(LCD_CS, LCD_SCK, LCD_D0, LCD_D1, LCD_D2, LCD_D3);
static Arduino_GFX *panel = new Arduino_NV3041A(bus, GFX_NOT_DEFINED, 0, true);
// Rotation 0 + IPS true = the vendor demo (factory image). 11-17 we picked 2/false by eye, but the panel had not
// been power-cycled since the factory firmware ran, and that state survives SWRESET. From a cold power-up 2/false
// gives a white, upside-down screen (11-18, 11-19). See SESSION_LOG 11-19.
// UNCERTAIN(D6): LVGL draws into partial buffers and flushes with draw16bitRGBBitmap directly on the
// panel (no full canvas) to save RAM; the vendor demos use Arduino_Canvas. Switch if tearing/garbage.
Arduino_GFX *gfx = panel;

bool display_begin(uint8_t backlight_pct) {
  if (!gfx->begin()) return false;
  gfx->fillScreen(0x0000);
  ledcAttach(LCD_BL, 5000, 8);
  backlight_set(backlight_pct);
  return true;
}

void backlight_set(uint8_t pct) { ledcWrite(LCD_BL, (uint32_t)pct * 255 / 100); }

// ---------- GT911 (minimal; same sequence as the archived bring-up firmware) ----------
static uint8_t gt_addr = 0;
static bool last_down = false;
static uint16_t last_x = 0, last_y = 0;
static uint32_t last_report_ms = 0;

static bool gt_write(uint16_t reg, uint8_t val) {
  Wire.beginTransmission(gt_addr);
  Wire.write(reg >> 8);
  Wire.write(reg & 0xFF);
  Wire.write(val);
  return Wire.endTransmission() == 0;
}

static bool gt_read(uint16_t reg, uint8_t *buf, size_t n) {
  Wire.beginTransmission(gt_addr);
  Wire.write(reg >> 8);
  Wire.write(reg & 0xFF);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom((int)gt_addr, (int)n) != (int)n) return false;
  for (size_t i = 0; i < n; i++) buf[i] = Wire.read();
  return true;
}

bool touch_begin() {
  pinMode(TP_INT, OUTPUT);
  pinMode(TP_RST, OUTPUT);
  digitalWrite(TP_INT, LOW);   // INT low during reset -> address 0x5D
  digitalWrite(TP_RST, LOW);
  delay(10);
  digitalWrite(TP_RST, HIGH);
  delay(10);
  delay(50);                   // GT911 datasheet: hold INT low 50 ms after reset (sync), then release
  pinMode(TP_INT, INPUT);
  delay(60);
  Wire.begin(TP_SDA, TP_SCL, 400000);
  for (uint8_t a : {0x5D, 0x14}) {
    Wire.beginTransmission(a);
    if (Wire.endTransmission() == 0) { gt_addr = a; return true; }
  }
  return false;
}

bool touch_read(uint16_t &x, uint16_t &y) {
  if (!gt_addr) return false;
  uint8_t st;
  if (gt_read(0x814E, &st, 1) && (st & 0x80)) {  // a new report is ready
    uint8_t n = st & 0x0F, p[4];
    if (n > 0 && gt_read(0x8150, p, 4)) {
      last_x = p[0] | (p[1] << 8);
      last_y = p[2] | (p[3] << 8);
      last_down = true;
    } else {
      last_down = false;
    }
    last_report_ms = millis();
    gt_write(0x814E, 0);
  }
  // A held finger keeps producing reports. If they stop, the release report was lost (failed read): let go, so a
  // hold-to-move (mount slew or focus drive) can't run on forever.
  if (last_down && millis() - last_report_ms > cfg::TOUCH_STALE_MS) last_down = false;
  // GT911 raw axes match the screen as displayed (rotation 0 on a cold-started panel; was "rotation 2", 11-19).
  x = last_x;
  y = last_y;
  return last_down;
}

uint32_t battery_pin_mv() { return analogReadMilliVolts(BATT_ADC); }

void power_down() {
  digitalWrite(EN, HIGH);  // driver off (the 10k pull-up keeps it off while the pin floats in sleep)
  backlight_set(0);        // Q2 has a 10k pull-down: stays off in sleep
  WiFi.mode(WIFI_OFF);
  diag::beforeSleep();
  logf("[power] deep sleep: switch off and swap the pack\n");
  delay(50);
  esp_deep_sleep_start();
}
