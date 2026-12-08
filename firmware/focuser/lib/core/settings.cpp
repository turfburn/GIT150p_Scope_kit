#include "settings.h"
#include <cmath>
#include <cstring>
#include "config.h"

static uint32_t crc32(const uint8_t *p, size_t n) {
  uint32_t c = 0xFFFFFFFFu;
  for (size_t i = 0; i < n; ++i) {
    c ^= p[i];
    for (int k = 0; k < 8; ++k) c = (c >> 1) ^ (0xEDB88320u & (0u - (c & 1u)));
  }
  return ~c;
}

Settings settings_defaults() {
  Settings s;
  std::memset(&s, 0, sizeof s);  // deterministic padding for the CRC
  s.version = Settings::VERSION;
  s.overshoot_um = (float)cfg::OVERSHOOT_UM_DEFAULT;
  s.run_ma = cfg::RUN_MA_DEFAULT;
  s.backlight_pct = cfg::BACKLIGHT_PCT_DEFAULT;
  s.jog_index = 1;
  s.batt_gain = (float)cfg::BATT_GAIN_DEFAULT;
  s.batt_offset_v = (float)cfg::BATT_OFFSET_V_DEFAULT;
  s.preset_cam = s.preset_vis = s.last_good = PRESET_UNSET;
  s.touch_lock = false;
  s.mm_per_turn = (float)cfg::MM_PER_TURN_DEFAULT;
  s.stop_bottom_mm = (float)cfg::STOP_BOTTOM_MM_DEFAULT;
  s.stop_top_mm = (float)cfg::STOP_TOP_MM_DEFAULT;
  s.soft_min_mm = (float)cfg::SOFT_MIN_MM_DEFAULT;
  s.soft_max_mm = (float)cfg::SOFT_MAX_MM_DEFAULT;
  s.approach_mm = (float)cfg::APPROACH_MM_DEFAULT;
  s.approach_ma = cfg::RUN_MA_DEFAULT;
  s.stall_sg = 0;
  std::strncpy(s.ap_ssid, cfg::AP_SSID_DEFAULT, sizeof s.ap_ssid - 1);
  std::strncpy(s.ap_pass, cfg::AP_PASS_DEFAULT, sizeof s.ap_pass - 1);
  settings_seal(s);
  return s;
}

template <typename T>
static bool clampv(T &v, T lo, T hi) {
  if (v < lo) { v = lo; return true; }
  if (v > hi) { v = hi; return true; }
  return false;
}

bool settings_sanitize(Settings &s) {
  bool ch = false;
  if (!(s.overshoot_um == s.overshoot_um)) { s.overshoot_um = (float)cfg::OVERSHOOT_UM_DEFAULT; ch = true; }  // NaN
  ch |= clampv(s.overshoot_um, (float)cfg::OVERSHOOT_UM_MIN, (float)cfg::OVERSHOOT_UM_MAX);
  ch |= clampv<uint16_t>(s.run_ma, cfg::RUN_MA_MIN, cfg::RUN_MA_MAX);
  ch |= clampv<uint8_t>(s.backlight_pct, 1, 100);
  ch |= clampv<uint8_t>(s.jog_index, 0, 2);
  ch |= clampv<uint8_t>(s.pod_led_code, 0, 2);
  ch |= clampv<uint8_t>(s.knob_um, 0, 50);
  ch |= clampv<uint8_t>(s.knob_drive, 0, 1);
  ch |= clampv<uint8_t>(s.usb_mode, USB_LOGS, USB_MOONLITE);
  ch |= clampv<uint8_t>(s.pad_link, 0, 1);
  if (!(s.batt_gain > 0.5f && s.batt_gain < 1.5f)) { s.batt_gain = 1.0f; ch = true; }
  ch |= clampv(s.batt_offset_v, -1.0f, 1.0f);
  // Geometry: keep every relationship the planner relies on.
  //   stop_bottom + gap <= soft_min < soft_max - 1 mm;  soft_max + overshoot + gap <= stop_top.
  auto fix = [&ch](float &v, float good) { if (!(v == v)) { v = good; ch = true; } };  // NaN
  fix(s.mm_per_turn, (float)cfg::MM_PER_TURN_DEFAULT);
  fix(s.stop_bottom_mm, (float)cfg::STOP_BOTTOM_MM_DEFAULT);
  fix(s.stop_top_mm, (float)cfg::STOP_TOP_MM_DEFAULT);
  fix(s.soft_min_mm, (float)cfg::SOFT_MIN_MM_DEFAULT);
  fix(s.soft_max_mm, (float)cfg::SOFT_MAX_MM_DEFAULT);
  fix(s.approach_mm, (float)cfg::APPROACH_MM_DEFAULT);
  // v2.7b (+7 mm travel, 11-18): a blob still holding the old defaults (top stop 9.6, soft max 8.0) gets the new
  // ones. Only that exact pair, so a value the user set by hand is kept. Found 11-20: SharpCap saw MaxStep 1610.
  if (std::fabs(s.stop_top_mm - 9.6f) < 0.001f && std::fabs(s.soft_max_mm - 8.0f) < 0.001f) {
    s.stop_top_mm = (float)cfg::STOP_TOP_MM_DEFAULT;
    s.soft_max_mm = (float)cfg::SOFT_MAX_MM_DEFAULT;
    ch = true;
  }
  ch |= clampv(s.mm_per_turn, (float)cfg::MM_PER_TURN_MIN, (float)cfg::MM_PER_TURN_MAX);
  ch |= clampv(s.stop_bottom_mm, -5.0f, 5.0f);
  ch |= clampv(s.stop_top_mm, s.stop_bottom_mm + 2.0f, 30.0f);
  const float gap = (float)cfg::LIMIT_GAP_MIN_MM;
  ch |= clampv(s.soft_min_mm, s.stop_bottom_mm + gap, s.stop_top_mm);
  ch |= clampv(s.soft_max_mm, s.soft_min_mm + 1.0f, s.stop_top_mm - gap - s.overshoot_um / 1000.0f);
  if (s.soft_max_mm < s.soft_min_mm + 1.0f) { s.soft_min_mm = s.soft_max_mm - 1.0f; ch = true; }  // stops very close
  ch |= clampv(s.approach_mm, 0.0f, 2.0f);
  ch |= clampv<uint16_t>(s.approach_ma, cfg::RUN_MA_MIN, s.run_ma);
  // Always terminated strings.
  s.ap_ssid[sizeof s.ap_ssid - 1] = s.ap_pass[sizeof s.ap_pass - 1] = 0;
  s.sta_ssid[sizeof s.sta_ssid - 1] = s.sta_pass[sizeof s.sta_pass - 1] = 0;
  if (std::strlen(s.ap_pass) < 8) {  // WPA2 minimum
    std::memset(s.ap_pass, 0, sizeof s.ap_pass);
    std::strncpy(s.ap_pass, cfg::AP_PASS_DEFAULT, sizeof s.ap_pass - 1);
    ch = true;
  }
  if (s.ap_ssid[0] == 0) { std::strncpy(s.ap_ssid, cfg::AP_SSID_DEFAULT, sizeof s.ap_ssid - 1); ch = true; }
  return ch;
}

void settings_seal(Settings &s) {
  s.version = Settings::VERSION;
  s.crc = crc32(reinterpret_cast<const uint8_t *>(&s), offsetof(Settings, crc));
}

bool settings_valid(const Settings &s) {
  return s.version == Settings::VERSION &&
         s.crc == crc32(reinterpret_cast<const uint8_t *>(&s), offsetof(Settings, crc));
}
