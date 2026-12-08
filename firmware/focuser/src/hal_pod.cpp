#include "hal_pod.h"
#include <Arduino.h>
#include <Wire.h>
#include "config.h"
#include "hal_board.h"

namespace {
// MCP23017 registers, IOCON.BANK = 0 (power-on default): A/B pairs are adjacent, so 16-bit values read as A then B.
constexpr uint8_t IODIRA = 0x00, IPOLA = 0x02, GPINTENA = 0x04, INTCONA = 0x08, IOCON = 0x0A, GPPUA = 0x0C,
                  INTFA = 0x0E,  // then INTFB, INTCAPA, INTCAPB, GPIOA, GPIOB
                  OLATA = 0x14;
// Pod interior LEDs (16_button_pod.md "Wiring, two brightness levels"): 4 x (3V3 - 1k - LED), cathodes on one wire
// that goes straight to PB3 and through a shared 1k to PA7. PB3 low = bright (~5.6 mA), PA7 low = dim (~1.1 mA).
// RULE: an LED pin that isn't lighting them must be an INPUT, never driven high (PB3 high + PA7 low = LEDs out and
// 3.3 mA from PB3 into PA7). So OLAT stays 0 on both pins and the level is chosen with IODIR alone.
constexpr uint16_t LED_DIM = pod::pmask(7), LED_BRIGHT = pod::pmask(11);  // PA7, PB3
constexpr uint16_t LED_PINS = LED_DIM | LED_BRIGHT;
constexpr uint16_t iodir(PodLed l) {  // 1 = input; only the pin that lights the LEDs is an output (low)
  return (uint16_t)(0xFFFF & ~(l == PodLed::Bright ? LED_BRIGHT : l == PodLed::Dim ? LED_DIM : 0));
}
uint8_t addr = 0;

bool wr16(uint8_t reg, uint16_t v) {
  Wire1.beginTransmission(addr);
  Wire1.write(reg);
  Wire1.write((uint8_t)(v & 0xFF));
  Wire1.write((uint8_t)(v >> 8));
  return Wire1.endTransmission() == 0;
}

bool rd(uint8_t reg, uint8_t *buf, uint8_t n) {
  Wire1.beginTransmission(addr);
  Wire1.write(reg);
  if (Wire1.endTransmission(false) != 0) return false;
  if (Wire1.requestFrom(addr, n) != n) return false;
  for (uint8_t i = 0; i < n; ++i) buf[i] = (uint8_t)Wire1.read();
  return true;
}
}  // namespace

namespace podhw {

void begin() {
  Wire1.begin(pins::POD_SDA, pins::POD_SCL, cfg::POD_I2C_HZ);
  Wire1.setTimeOut(5);  // ms: a missing or shorted pod must not stall the loop
}

uint8_t probe(PodLed led) {
  for (uint8_t a = cfg::POD_ADDR_FIRST; a <= cfg::POD_ADDR_LAST; ++a) {
    Wire1.beginTransmission(a);
    if (Wire1.endTransmission() != 0) continue;
    addr = a;
    // IOCON: BANK 0, sequential addressing, INT pins push-pull (unused). OLAT = 0 first (an LED pin is only ever
    // driven low), then IODIR for the LED level (all other pins inputs), not inverted, pull-ups on, change latch on
    // every key/encoder pin (compare with the previous value), so INTF/INTCAP catch an edge between polls.
    const uint16_t dir = iodir(led);
    uint8_t chk[4] = {0, 0, 0, 0};
    bool ok = wr16(IOCON, 0x0000) && wr16(OLATA, 0x0000) && wr16(IODIRA, dir) && wr16(IPOLA, 0x0000) &&
              wr16(GPPUA, 0xFFFF) && wr16(INTCONA, 0x0000) && wr16(GPINTENA, (uint16_t)~LED_PINS) &&
              rd(IODIRA, chk, 2) && chk[0] == (uint8_t)dir && chk[1] == (uint8_t)(dir >> 8) &&
              rd(GPPUA, chk + 2, 2) && chk[2] == 0xFF && chk[3] == 0xFF;
    if (ok) return a;  // read-back of IODIR + pull-ups proves it's an MCP23017 that took the setup
  }
  addr = 0;
  return 0;
}

bool setLed(PodLed led) {
  if (!addr) return false;
  uint8_t chk[2] = {0, 0};
  const uint16_t dir = iodir(led);  // OLAT is already 0 on both LED pins (probe), so IODIR alone sets the level
  return wr16(OLATA, 0x0000) && wr16(IODIRA, dir) && rd(IODIRA, chk, 2) && chk[0] == (uint8_t)dir &&
         chk[1] == (uint8_t)(dir >> 8);
}

bool read(PodSample &s) {
  if (!addr) return false;
  uint8_t b[6];
  if (!rd(INTFA, b, 6)) return false;
  s.intf = (uint16_t)(b[0] | (b[1] << 8));
  s.intcap = (uint16_t)(b[2] | (b[3] << 8));
  s.gpio = (uint16_t)(b[4] | (b[5] << 8));
  return true;
}

}  // namespace podhw
