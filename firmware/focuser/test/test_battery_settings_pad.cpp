#include <cstring>
#include "battery.h"
#include "check.h"
#include "config.h"
#include "padproto.h"
#include "settings.h"

static uint32_t mv_for(double pack_v) { return (uint32_t)(pack_v / cfg::DIVIDER_RATIO * 1000.0 + 0.5); }

TEST(battery_leak_with_pack_off_is_absent_not_cutoff) {
  Battery b;
  const uint32_t mv = (uint32_t)(1.41 / cfg::DIVIDER_RATIO * 1000.0);  // 11-22 bench: pack off, USB in
  for (uint32_t t = 0; t < 20000; t += 500) CHECK(b.update(mv, false, t) == BattState::Absent);
}

TEST(battery_collapse_while_moving_is_cutoff) {
  Battery b;
  const uint32_t ok = (uint32_t)(7.4 / cfg::DIVIDER_RATIO * 1000.0), dead = (uint32_t)(2.0 / cfg::DIVIDER_RATIO * 1000.0);
  CHECK(b.update(ok, false, 0) == BattState::Ok);
  CHECK(b.update(dead, true, 100) == BattState::Cutoff);
}

TEST(battery_absent_on_usb_bench) {
  Battery b;
  CHECK(b.update(0, false, 0) == BattState::Absent);
  CHECK_EQ(b.percent(), -1);
}

TEST(battery_ok_warn_hysteresis) {
  Battery b;
  CHECK(b.update(mv_for(7.4), false, 0) == BattState::Ok);
  for (int i = 0; i < 60; ++i) b.update(mv_for(6.5), false, i * 250);
  CHECK(b.state() == BattState::Warn);
  for (int i = 0; i < 60; ++i) b.update(mv_for(6.7), false, 20000 + i * 250);  // inside hysteresis
  CHECK(b.state() == BattState::Warn);
  for (int i = 0; i < 60; ++i) b.update(mv_for(7.0), false, 40000 + i * 250);
  CHECK(b.state() == BattState::Ok);
}

TEST(battery_cutoff_needs_hold_time_and_latches) {
  Battery b;
  b.update(mv_for(5.8), false, 0);
  CHECK(b.state() != BattState::Cutoff);
  b.update(mv_for(5.8), false, 4000);
  CHECK(b.state() != BattState::Cutoff);
  b.update(mv_for(5.8), false, 5100);
  CHECK(b.state() == BattState::Cutoff);
  b.update(mv_for(8.4), false, 6000);  // latched until reset
  CHECK(b.state() == BattState::Cutoff);
  b.reset();
  b.update(mv_for(8.4), false, 7000);
  CHECK(b.state() == BattState::Ok);
}

TEST(battery_sag_while_moving_ignored_above_floor) {
  Battery b;
  b.update(mv_for(7.4), false, 0);
  for (int i = 1; i < 100; ++i) b.update(mv_for(5.9), true, i * 250);  // sag under load
  CHECK(b.state() != BattState::Cutoff);
  b.update(mv_for(5.4), true, 30000);                                   // below the moving floor
  CHECK(b.state() == BattState::Cutoff);
}

TEST(battery_calibration_and_percent) {
  Battery b;
  b.setCalibration(1.02f, -0.05f);
  b.update(mv_for(7.2), false, 0);
  CHECK(std::abs(b.volts() - (7.2 * 1.02 - 0.05)) < 0.02);
  Battery c;
  c.update(mv_for(8.4), false, 0);
  CHECK_EQ(c.percent(), 100);
}

TEST(settings_defaults_valid_and_sealed) {
  Settings s = settings_defaults();
  CHECK(settings_valid(s));
  CHECK_EQ((int)s.run_ma, 300);
  CHECK(s.preset_cam == PRESET_UNSET);
  CHECK_STR(s.ap_ssid, "ScopeFocuser");
}

TEST(settings_corruption_detected) {
  Settings s = settings_defaults();
  s.run_ma = 650;  // changed without re-sealing
  CHECK(!settings_valid(s));
  settings_seal(s);
  CHECK(settings_valid(s));
}

TEST(settings_sanitize_clamps) {
  Settings s = settings_defaults();
  s.run_ma = 2000;
  s.overshoot_um = 10.0f;
  s.backlight_pct = 0;
  std::strcpy(s.ap_pass, "short");
  CHECK(settings_sanitize(s));
  CHECK_EQ((int)s.run_ma, 700);
  CHECK(s.overshoot_um >= 130.0f);
  CHECK_EQ((int)s.backlight_pct, 1);
  CHECK_STR(s.ap_pass, "focus1234");
  Settings ok = settings_defaults();
  CHECK(!settings_sanitize(ok));
}

TEST(settings_pod_led_old_blob_reads_dim) {
  Settings s = settings_defaults();       // padding zeroed, as in every saved blob before the field existed
  CHECK_EQ((int)pod_led_level(s), 1);     // dim
  for (int l = 0; l < 3; ++l) { pod_led_set(s, (uint8_t)l); CHECK_EQ((int)pod_led_level(s), l); }
  s.pod_led_code = 7;                     // garbage
  CHECK(settings_sanitize(s));
  CHECK(pod_led_level(s) <= 2);
}

TEST(settings_pad_link_old_blob_reads_off) {
  Settings s = settings_defaults();  // old blobs have 0 in this padding byte, like the defaults
  CHECK_EQ((int)s.pad_link, 0);      // off: the laptop-only setup (the author 12-01)
  CHECK_EQ((int)s.usb_mode, (int)USB_LOGS);
  s.pad_link = 1;
  CHECK(!settings_sanitize(s));
  s.pad_link = 9;                    // garbage
  CHECK(settings_sanitize(s));
  CHECK_EQ((int)s.pad_link, 1);
}

TEST(settings_old_v27_travel_migrates) {
  Settings s = settings_defaults();
  s.stop_top_mm = 9.6f;   // pre-v2.7b defaults
  s.soft_max_mm = 8.0f;
  CHECK(settings_sanitize(s));
  CHECK(s.stop_top_mm > 16.5f && s.stop_top_mm < 16.7f);
  CHECK(s.soft_max_mm > 14.9f && s.soft_max_mm < 15.1f);
  Settings own = settings_defaults();
  own.stop_top_mm = 12.0f;  // set by hand: kept
  own.soft_max_mm = 10.0f;
  settings_sanitize(own);
  CHECK(own.stop_top_mm > 11.9f && own.stop_top_mm < 12.1f);
  CHECK(own.soft_max_mm > 9.9f && own.soft_max_mm < 10.1f);
}

TEST(pad_press_hb_release) {
  PadTx p;
  CHECK_STR(p.press('N', 1000), "move N");
  CHECK_STR(p.tick(1100), "");
  CHECK_STR(p.tick(1200), "hb");
  CHECK_STR(p.tick(1300), "");
  CHECK_STR(p.tick(1400), "hb");
  CHECK_STR(p.release(), "stop");
  CHECK_STR(p.tick(2000), "");
  CHECK_STR(p.release(), "");
  CHECK_STR(p.press('X', 0), "");
}

TEST(pad_abort_rate_af) {
  PadTx p;
  p.press('E', 0);
  CHECK_STR(p.abortAll(), "abort");
  CHECK(!p.held());
  CHECK_STR(p.rate(+1), "rate+");
  CHECK_STR(p.rate(-1), "rate-");
  CHECK_STR(p.autofocus(false), "af");
  CHECK_STR(p.autofocus(true), "afb");
  CHECK_STR(p.requestTargets(), "targets");
  CHECK_STR(p.gotoTarget(12), "goto 12");
  CHECK_STR(p.gotoTarget(-1), "");
}

TEST(pad_parse_host_lines) {
  CHECK(pad_parse_host("RATE 3").kind == PadIn::Rate);
  CHECK_EQ(pad_parse_host("RATE 3").rate, 3);
  CHECK(pad_parse_host("MOUNT ok").mount_ok);
  CHECK(!pad_parse_host("MOUNT none").mount_ok);
  CHECK_STR(pad_parse_host("MSG Centered 0.4'").text, "Centered 0.4'");
  CHECK(pad_parse_host("garbage").kind == PadIn::None);
}

TEST(pad_parse_targets) {
  PadIn a = pad_parse_host("TGT 3|Dumbbell M27 [T2]|EAA-Bright|7.4|58");
  CHECK(a.kind == PadIn::Target);
  CHECK_EQ(a.target.id, 3);
  CHECK_STR(a.target.name, "Dumbbell M27 [T2]");
  CHECK_STR(a.target.type, "EAA-Bright");
  CHECK(a.target.mag > 7.39f && a.target.mag < 7.41f);
  CHECK_EQ(a.target.alt, 58);
  PadIn b = pad_parse_host("TGT 4|Almach [T1]|Stars||");   // unknown mag / alt
  CHECK(b.kind == PadIn::Target);
  CHECK(b.target.mag == 99.0f);
  CHECK_EQ(b.target.alt, -99);
  CHECK(pad_parse_host("TGT 5|only-two").kind == PadIn::None);   // malformed
  CHECK(pad_parse_host("TGT |x|y|1|2").kind == PadIn::None);
  PadIn e = pad_parse_host("TGTEND 42");
  CHECK(e.kind == PadIn::TargetsEnd);
  CHECK_EQ(e.rate, 42);
}

TEST(pad_hold_capped) {
  PadTx p;
  CHECK_STR(p.press('W', 1000), "move W");
  CHECK_STR(p.tick(1000 + cfg::PAD_HOLD_MAX_MS - 1), "hb");
  CHECK_STR(p.tick(1000 + cfg::PAD_HOLD_MAX_MS), "stop");   // stuck press ends the slew
  CHECK(!p.held());
  CHECK(p.capped());
  CHECK_STR(p.tick(1000 + cfg::PAD_HOLD_MAX_MS + 400), "");  // no more hb
  CHECK_STR(p.release(), "");                                // the late release sends nothing
  CHECK_STR(p.press('W', 50000), "move W");                  // pressing again works
  CHECK(!p.capped());
}

TEST(battery_new_thresholds) {
  CHECK(cfg::BATT_CUTOFF_V >= 6.4 - 1e-9);   // above the display brown-out (U13)
  CHECK(cfg::BATT_WARN_V > cfg::BATT_CUTOFF_V + cfg::BATT_HYST_V);
  Battery b;
  for (int i = 0; i < 40; ++i) b.update(mv_for(6.3), false, i * 250);  // 10 s at 6.3 V
  CHECK(b.state() == BattState::Cutoff);
}

RUN_TESTS()
