// Runtime settings (saved to NVS as one versioned blob). Physical tunables live here, not in
// code, so most corrections from the bench need no reflash.
#pragma once
#include <cstddef>
#include <cstdint>

struct Settings {
  static constexpr uint16_t VERSION = 2;  // v2: scale, stops, limits, approach, stall
  uint16_t version = VERSION;
  // USB port use at boot (docs/design/moonlite_usb.md): 0 = logs + text commands, 1 = Moonlite (no logs on USB).
  // Sits in the padding after `version` (0 in older blobs = logs), so VERSION and the CRC layout are unchanged.
  uint8_t usb_mode;
  // Wi-Fi pad link (pad slews, Targets, box AF/Bahtinov, pod slew keys): 1 = on. Also in the old padding; older blobs
  // read 0 = off, the laptop-only setup (the author 12-01). Wi-Fi Alpaca is not affected.
  uint8_t pad_link;
  float overshoot_um;      // STANDIN(U6) via cfg default
  uint16_t run_ma;         // STANDIN(U4)
  uint8_t backlight_pct;
  uint8_t jog_index;       // 0..2 -> cfg::JOG_STEPS_UM
  float batt_gain;         // STANDIN(U7)
  float batt_offset_v;
  int32_t preset_cam;      // STANDIN(U17): INT32_MIN = not set
  int32_t preset_vis;
  int32_t last_good;       // Last Good Focus, position only (no clock)
  bool touch_lock;
  // Pod interior LEDs. Sits in what was padding after touch_lock, so the layout, VERSION and CRC of older blobs are
  // unchanged; those read 0 here, which is why 0 means dim (the default), not off. Use pod_led_level() to read it.
  uint8_t pod_led_code;    // 0 = dim, 1 = off, 2 = bright
  // Also in the old padding (0 in older blobs): knob FOCUS-mode step in um (0 = default 10), knob mode.
  uint8_t knob_um;
  uint8_t knob_drive;      // 1 = the pod knob drives focus, 0 = rate / step (push switches)
  // Geometry (mm on the CAD scale, 0 = drawtube fully in). Positions are stored in µsteps, so these can
  // be corrected without losing the position; re-zero after changing mm_per_turn or stop_bottom_mm.
  float mm_per_turn;       // UNCERTAIN(C12): 1.05556 from teeth vs 1.053 in the docs
  float stop_bottom_mm;    // STANDIN(C3): -0.50; re-zero sets the position to this
  float stop_top_mm;       // STANDIN(C3): 16.60 overtravel tab (v2.7b)
  float soft_min_mm;       // STANDIN(U12)
  float soft_max_mm;       // STANDIN(U12)
  float approach_mm;       // STANDIN(D17): slow, low-current zone inside each soft limit (0 = off)
  uint16_t approach_ma;    // STANDIN(D17): current in the approach zone (torque cap)
  uint8_t stall_sg;        // STUB(D18): StallGuard threshold for a stall stop, 0 = off (log only)
  char ap_ssid[33];        // STANDIN(D3)
  char ap_pass[65];
  char sta_ssid[33];       // optional network to join first ("" = AP only)
  char sta_pass[65];
  uint32_t crc;            // over every byte before this field
};

constexpr int32_t PRESET_UNSET = INT32_MIN;
static_assert(offsetof(Settings, mm_per_turn) == offsetof(Settings, touch_lock) + 4,
              "pod_led_code must stay inside the old padding (else bump VERSION)");
static_assert(offsetof(Settings, usb_mode) == 2 && offsetof(Settings, pad_link) == 3 &&
                  offsetof(Settings, overshoot_um) == 4,
              "usb_mode / pad_link must stay inside the old padding (else bump VERSION)");
constexpr uint8_t USB_LOGS = 0, USB_MOONLITE = 1;

// Pod LED level 0 off / 1 dim / 2 bright <-> stored code (0 dim, 1 off, 2 bright).
inline uint8_t pod_led_level(const Settings &s) { return s.pod_led_code == 1 ? 0 : s.pod_led_code == 2 ? 2 : 1; }
inline uint8_t knob_focus_um(const Settings &s) { return s.knob_um ? s.knob_um : 10; }
inline void pod_led_set(Settings &s, uint8_t level) { s.pod_led_code = level == 0 ? 1 : level >= 2 ? 2 : 0; }

Settings settings_defaults();
// Clamps every field into range; returns true if anything changed.
bool settings_sanitize(Settings &s);
// Blob helpers: fill crc / check version + crc. A bad blob means "use defaults".
void settings_seal(Settings &s);
bool settings_valid(const Settings &s);
