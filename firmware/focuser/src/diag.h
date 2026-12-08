// Shutdown diagnostics (11-27, the author: random shutdowns with the hardware checked).
// Answers "why did the box go off, and what was it doing just before?":
//  - Reset reason + wake cause at every boot (power loss / brown-out / panic / watchdog / our own deep sleep).
//  - A snapshot + event ring in RTC memory (survives every reset except a real power loss), updated live.
//  - An "alive" record in NVS every DIAG_ALIVE_MS, so even a real power loss leaves uptime and battery behind.
//  - A boot history (last DIAG_HIST boots) in NVS. Serial "diag" prints it all; "diag clear" wipes it.
//  - A 1 Hz heartbeat line on serial ("HB ..."); "diag hb off" / "diag hb on".
#pragma once
#include <cstdint>

namespace diag {

enum Ev : uint8_t {
  EV_NONE = 0,
  EV_BOOT,
  EV_MOVE_START,   // val = target-independent: position at start (usteps)
  EV_MOVE_END,     // val = 1 normal, 0 cut short
  EV_TMC_FAULT,
  EV_VM_LOST,      // driver stopped answering (VM / pack gone?)
  EV_VM_BACK,
  EV_STALL,
  EV_JAM,
  EV_BATT_CUTOFF,  // val = mV
  EV_BATT_SENSE,   // sense wire lost
  EV_POWER_DOWN,   // our deep sleep
  EV_POD_FOUND,
  EV_POD_LOST,
  EV_WIFI_STA,     // val = stations on the AP
  EV_PAD_LINK,     // val = 1 up, 0 down
  EV_AZ_START,
  EV_AZ_END,       // val = 1 confirmed
  EV_HEAP_LOW,     // val = free bytes
  EV_COUNT
};

struct Live {          // what App knows; diag reads heap, Wi-Fi and temperature itself
  float batt_v;
  bool moving;
  uint8_t inhibits;
};

void begin();                        // first thing in setup(), after log_begin()
void tick(uint32_t now, const Live &l);
void event(Ev e, int32_t val = 0);
void beforeSleep();                  // flush to NVS before our own deep sleep
void serialCommand(const char *arg); // "diag", "diag clear", "diag hb on|off"
// One line for the boot toast when the last session did NOT end in a normal switch-off; "" otherwise.
const char *lastShutdownText();

}  // namespace diag
