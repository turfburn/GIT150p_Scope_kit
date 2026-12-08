// JC4827W543 board: pins, logging, display, touch, backlight, battery ADC.
// Display/touch pins are fixed by the board (vendor schematic V1.1, docs/vendor/JC4827W543/README.md).
#pragma once
#include <Arduino.h>
#include <Arduino_GFX_Library.h>

namespace pins {
constexpr int LCD_CS = 45, LCD_SCK = 47, LCD_D0 = 21, LCD_D1 = 48, LCD_D2 = 40, LCD_D3 = 39, LCD_BL = 1;
constexpr int TP_SDA = 8, TP_SCL = 4, TP_INT = 3, TP_RST = 38;
// CLAUDE.md pin plan (P3 / P4 / P2). Header pin-1 order still to be confirmed with gpio_toggle (U3).
constexpr int STEP = 6, DIR = 7, EN = 15;  // EN active low, 10k pull-up on the carrier (R2)
constexpr int TMC_TX = 17, TMC_RX = 18;    // PDN_UART: TX via 1k, RX direct
constexpr int BATT_ADC = 9;                // ADC1: works with Wi-Fi on
constexpr int POD_SDA = 16, POD_SCL = 14;  // button pod I2C (P3-4 / P2-3), Wire1; pull-ups in the pod
// NEVER USE: IO46 (strapping pin), IO5 (on-board 1S BAT divider via R25),
// IO0/2/10-13/41/42 (LCD TE, SD card, speaker amp), IO19/20 (native USB), IO33-37 (PSRAM).
}  // namespace pins

void log_begin();
void logf(const char *fmt, ...);   // USB (unless off) + UART0 on P1
void log_usb(bool on);             // off while the USB port speaks Moonlite; P1 still gets every line
void usb_write(const char *s);     // protocol replies: always sent, never dropped for logs
void usb_poll();                   // call every loop: keeps a just-written reply moving (HWCDC stall)

extern Arduino_GFX *gfx;   // full-frame canvas over the NV3041A (vendor demos use the canvas too)
bool display_begin(uint8_t backlight_pct);
void backlight_set(uint8_t pct);
bool touch_begin();
// Returns true while a finger is down; holds the last state between GT911 reports.
bool touch_read(uint16_t &x, uint16_t &y);
uint32_t battery_pin_mv();
// Battery cut-off: backlight off, Wi-Fi off, driver EN high, then deep sleep with no wake source (only a reset or
// a power cycle wakes it). Never returns.
[[noreturn]] void power_down();
