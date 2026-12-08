// Approach zone (slow + low current near the soft limits) and runtime geometry settings.
#include "check.h"
#include "config.h"
#include "fake_stepper.h"
#include "settings.h"
#include "units.h"

static const int32_t OS = 455, MAXP = 24253, ZONE = 1516;  // 0.5 mm zone

static Focuser make(FakeStepper &s, int32_t start) {
  Focuser f(s);
  f.setOvershoot(OS);
  f.setLimits(0, MAXP);
  f.setApproachZone(ZONE);
  f.begin(start);
  return f;
}

TEST(inward_into_zone_splits_fast_then_slow) {
  FakeStepper s;
  Focuser f = make(s, 10000);
  f.moveTo(200, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 200);
  CHECK_EQ((int)s.legs.size(), 2);
  CHECK_EQ(s.legs[0].first, ZONE);   // fast to the zone boundary
  CHECK(!s.legs[0].second);
  CHECK_EQ(s.legs[1].first, 200);    // slow the rest
  CHECK(s.legs[1].second);
  CHECK(!s.slow);                    // back to normal at rest
}

TEST(outward_to_soft_max_overshoot_runs_slow_in_zone) {
  FakeStepper s;
  Focuser f = make(s, 10000);
  f.moveTo(MAXP, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), MAXP);
  // legs: fast to max-zone, slow to max+OS, then the inward return (away from the top: fast).
  CHECK_EQ((int)s.legs.size(), 3);
  CHECK_EQ(s.legs[0].first, MAXP - ZONE);
  CHECK(!s.legs[0].second);
  CHECK_EQ(s.legs[1].first, MAXP + OS);
  CHECK(s.legs[1].second);
  CHECK_EQ(s.legs[2].first, MAXP);
  CHECK(!s.legs[2].second);
}

TEST(mid_travel_moves_stay_fast) {
  FakeStepper s;
  Focuser f = make(s, 10000);
  f.moveTo(12000, Source::UI);
  run_until_idle(f, s);
  for (auto &l : s.legs) CHECK(!l.second);
}

TEST(already_inside_zone_all_slow) {
  FakeStepper s;
  Focuser f = make(s, 900);
  f.moveTo(300, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ((int)s.legs.size(), 1);
  CHECK(s.legs[0].second);
}

TEST(hold_in_goes_slow_at_boundary) {
  FakeStepper s;
  s.rate = 500;
  Focuser f = make(s, 4000);
  f.holdStart(-1, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 0);
  CHECK_EQ(s.legs[0].first, ZONE);
  CHECK(s.legs.back().second);
}

TEST(halt_in_fast_part_does_not_continue_slow) {
  FakeStepper s;
  s.rate = 500;
  Focuser f = make(s, 10000);
  f.moveTo(200, Source::UI);
  s.step(); f.update();
  f.halt();
  run_until_idle(f, s);
  CHECK_EQ((int)s.legs.size(), 1);
  CHECK(f.position() > ZONE);
}

TEST(zone_off_means_no_split) {
  FakeStepper s;
  Focuser f = make(s, 10000);
  f.setApproachZone(0);
  f.moveTo(200, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ((int)s.legs.size(), 1);
  CHECK(!s.legs[0].second);
}

TEST(mm_per_turn_runtime_scale) {
  units::set_mm_per_turn(1.053);
  CHECK(units::um_per_ustep() > 0.3290 && units::um_per_ustep() < 0.3291);
  CHECK_EQ(units::mm_to_usteps(1.053), 3200);
  units::set_mm_per_turn(cfg::MM_PER_TURN_DEFAULT);
  CHECK_EQ(units::mm_to_usteps(cfg::MM_PER_TURN_DEFAULT), 3200);
}

TEST(settings_geometry_defaults_and_v2) {
  Settings s = settings_defaults();
  CHECK_EQ((int)Settings::VERSION, 2);
  CHECK(s.mm_per_turn > 1.0555f && s.mm_per_turn < 1.0556f);
  CHECK(s.stop_bottom_mm == -0.5f);
  CHECK(s.stop_top_mm == 16.6f);
  CHECK(!settings_sanitize(s));
  CHECK_EQ((int)s.approach_ma, 300);
  CHECK_EQ((int)s.stall_sg, 0);
}

TEST(settings_geometry_relationships_enforced) {
  Settings s = settings_defaults();
  s.soft_min_mm = -0.45f;  // closer than 0.2 mm to the bottom stop
  s.soft_max_mm = 9.5f;    // no room for the overshoot before the top stop
  s.mm_per_turn = 7.0f;
  s.approach_ma = 650;     // above run current
  CHECK(settings_sanitize(s));
  CHECK(s.soft_min_mm >= s.stop_bottom_mm + 0.2f - 1e-4f);
  CHECK(s.soft_max_mm + s.overshoot_um / 1000.0f <= s.stop_top_mm - 0.2f + 1e-4f);
  CHECK(s.mm_per_turn <= 3.0f);
  CHECK(s.approach_ma <= s.run_ma);
}

TEST(settings_stops_too_close_still_consistent) {
  Settings s = settings_defaults();
  s.stop_bottom_mm = 0.0f;
  s.stop_top_mm = 1.0f;    // clamped to bottom + 2 mm
  settings_sanitize(s);
  CHECK(s.stop_top_mm >= 2.0f - 1e-4f);
  CHECK(s.soft_min_mm < s.soft_max_mm);
}

RUN_TESTS()
