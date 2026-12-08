// Button pod hardware: MCP23017 (Waveshare IO Expansion Board) on its own I2C bus, Wire1 = SDA IO16 / SCL IO14.
// Touch keeps Wire (IO8/IO4). No INT line (no free pin): the app polls. Register access only, no library.
#pragma once
#include <cstdint>
#include "pod.h"

// Pod interior LEDs: PA7 low = dim, PB3 low = bright (docs/design/button_pod.md).
enum class PodLed : uint8_t { Off, Dim, Bright };

namespace podhw {
void begin();                   // starts Wire1; harmless with no pod fitted
// Looks for an MCP23017 at 0x20..0x27 and configures it (LED pins set to `led`; keys/encoder inputs, pull-ups,
// change latch on). Returns the address, or 0 if none answered.
uint8_t probe(PodLed led);
// Sets the LED level (read back). false = no answer.
bool setLed(PodLed led);
// One poll: INTF, INTCAP and GPIO in a single 6-byte read (reading clears the latch). false = no answer.
bool read(PodSample &s);
}  // namespace podhw
