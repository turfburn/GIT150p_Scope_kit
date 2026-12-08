#include "check.h"
#include "config.h"
#include "fake_stepper.h"
#include "focuser.h"
#include "loaddet.h"

static LoadDetector probe_det() {
  LoadDetector d;
  d.setConfig({600, 25, 0.5f, 3});
  return d;
}

TEST(learns_baseline_after_warmup_then_trips_on_sustained_drop) {
  LoadDetector d = probe_det();
  d.reset(0);
  uint32_t t = 0;
  for (; t < 600; t += 20) CHECK(!d.sample(20, t));      // warm-up: low readings ignored
  for (int i = 0; i < 25; ++i, t += 20) d.sample(200, t);  // free running
  CHECK(d.ready());
  CHECK(d.baseline() > 199.0f && d.baseline() < 201.0f);
  CHECK(!d.sample(90, t)); t += 20;                        // 2 low samples: not yet
  CHECK(!d.sample(90, t)); t += 20;
  CHECK(d.sample(90, t));                                  // 3rd in a row: trip
  CHECK(d.sample(250, t + 20));                            // latched
}

TEST(single_dips_do_not_trip) {
  LoadDetector d = probe_det();
  d.reset(0);
  uint32_t t = 600;
  for (int i = 0; i < 25; ++i, t += 20) d.sample(200, t);
  for (int i = 0; i < 50; ++i, t += 20) CHECK(!d.sample(i % 3 == 2 ? 200 : 80, t));  // 2 low, 1 ok, repeat
  CHECK_EQ((int)d.minSg(), 80);
}

TEST(no_reading_ignored_and_blind_baseline_never_trips) {
  LoadDetector d = probe_det();
  d.reset(0);
  uint32_t t = 600;
  for (int i = 0; i < 25; ++i, t += 20) { CHECK(!d.sample(0xFFFF, t)); }
  CHECK(!d.ready());
  for (int i = 0; i < 25; ++i, t += 20) d.sample(0, t);  // SG gives nothing at this speed
  CHECK(d.blind());
  for (int i = 0; i < 10; ++i, t += 20) CHECK(!d.sample(0, t));
}

TEST(jam_setting_is_much_coarser_than_probe) {
  CHECK(cfg::JAM_FRAC < cfg::PROBE_FRAC_DEFAULT / 1.5f);
  LoadDetector j;
  j.setConfig({cfg::JAM_WARMUP_MS, cfg::JAM_BASELINE_N, cfg::JAM_FRAC, cfg::JAM_CONSEC});
  j.reset(0);
  uint32_t t = cfg::JAM_WARMUP_MS;
  for (int i = 0; i < 3; ++i, t += 100) j.sample(200, t);
  for (int i = 0; i < 10; ++i, t += 100) CHECK(!j.sample(90, t));  // what trips the probe: not a jam
  for (int i = 0; i < 2; ++i, t += 100) CHECK(!j.sample(30, t));
  CHECK(j.sample(30, t));                                            // heavy load for 0.3 s: jam
}

TEST(probe_ignores_soft_limits_and_runs_slow) {
  FakeStepper s;
  Focuser f(s);
  f.setOvershoot(455);
  f.setLimits(0, 24000);
  f.setApproachZone(1500);
  f.begin(3000);
  CHECK(f.probe(-2500, Source::Internal) == MoveResult::Started);  // below the soft min
  CHECK(f.isProbing());
  CHECK_EQ((int)s.legs.size(), 1);
  CHECK(s.legs[0].first == -2500 && s.legs[0].second);           // one leg, slow all the way
  s.rate = 1000;
  s.step();
  f.abortMove();                                                    // detector tripped
  CHECK(!f.isMoving());
  CHECK(!f.isProbing());
  CHECK(!s.en);                                                     // driver off
  CHECK_EQ(f.position(), 2000);
}

TEST(probe_refused_when_inhibited_or_moving) {
  FakeStepper s;
  Focuser f(s);
  f.setLimits(0, 24000);
  f.begin(3000);
  f.setInhibit(INH_BATTERY, true);
  CHECK(f.probe(-2500, Source::Internal) == MoveResult::Refused);
  f.setInhibit(INH_BATTERY, false);
  f.moveTo(5000, Source::UI);
  CHECK(f.probe(-2500, Source::Internal) == MoveResult::Refused);
}

TEST(normal_moves_still_clamp_to_soft_limits_after_a_probe) {
  FakeStepper s;
  Focuser f(s);
  f.setLimits(0, 24000);
  f.begin(3000);
  f.probe(-2500, Source::Internal);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), -2500);
  CHECK(!f.isProbing());
  f.moveTo(-9999, Source::UI);
  run_until_idle(f, s);
  CHECK(f.position() >= 0);  // a normal move never goes below the soft min
}

RUN_TESTS()

TEST(probe_average_rides_through_electrical_ripple_and_trips_on_real_load) {
  // Bench 11-19 at 0.2 rev/s: raw SG cycles ~70,70,46,46,(70) every 5 samples; the 50 % threshold sits at ~30.
  LoadDetector d;
  d.setConfig({600, 25, 0.5f, 3, 5});
  d.reset(0);
  uint32_t t = 600;
  const uint16_t rip[5] = {70, 70, 46, 46, 22};  // includes a dip well below the threshold
  for (int i = 0; i < 25 + 4; ++i, t += 20) d.sample(rip[i % 5], t);
  CHECK(d.ready());
  CHECK(d.baseline() > 45.0f && d.baseline() < 55.0f);
  for (int i = 0; i < 200; ++i, t += 20) CHECK(!d.sample(rip[i % 5], t));  // ripple alone never trips
  bool tripped = false;
  for (int i = 0; i < 40 && !tripped; ++i, t += 20) tripped = d.sample(rip[i % 5] / 3, t);  // load triples
  CHECK(tripped);
}

TEST(avg_one_is_raw_behaviour) {
  LoadDetector d;
  d.setConfig({0, 2, 0.5f, 1, 1});
  d.reset(0);
  d.sample(100, 0);
  d.sample(100, 20);
  CHECK(d.sample(40, 40));
}
