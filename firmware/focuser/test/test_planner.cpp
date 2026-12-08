#include "check.h"
#include "config.h"
#include "planner.h"
#include "units.h"

TEST(units_match_gearing) {
  // 2.0 mm x 38/72 = 1.05556 mm per motor turn; /3200 = 0.32986 µm per µstep.
  CHECK(units::um_per_ustep() > 0.3298 && units::um_per_ustep() < 0.3299);
  CHECK_EQ(units::mm_to_usteps(8.0), 24253);
  CHECK_EQ(units::um_to_usteps(150.0), 455);
  CHECK(std::abs(units::usteps_to_mm(units::mm_to_usteps(5.312)) - 5.312) < 0.0002);
}

TEST(inward_target_single_leg) {
  Plan p = plan_move(5000, 3000, 455, 0, 24253);
  CHECK_EQ(p.n, 1);
  CHECK_EQ(p.leg[0], 3000);
  CHECK_EQ(p.target, 3000);
  CHECK(!p.clamped);
}

TEST(outward_target_overshoots_then_returns) {
  Plan p = plan_move(3000, 5000, 455, 0, 24253);
  CHECK_EQ(p.n, 2);
  CHECK_EQ(p.leg[0], 5455);
  CHECK_EQ(p.leg[1], 5000);
  CHECK(p.leg[1] < p.leg[0]);  // final leg inward
}

TEST(same_position_no_move) {
  Plan p = plan_move(3000, 3000, 455, 0, 24253);
  CHECK_EQ(p.n, 0);
}

TEST(target_clamped_to_limits) {
  Plan hi = plan_move(1000, 999999, 455, 0, 24253);
  CHECK(hi.clamped);
  CHECK_EQ(hi.target, 24253);
  CHECK_EQ(hi.leg[0], 24253 + 455);  // overshoot may pass soft max (stays inside the mechanical stop)
  CHECK_EQ(hi.leg[1], 24253);
  Plan lo = plan_move(1000, -50, 455, 0, 24253);
  CHECK(lo.clamped);
  CHECK_EQ(lo.n, 1);
  CHECK_EQ(lo.leg[0], 0);
}

TEST(below_soft_min_after_rezero_moves_out_and_settles) {
  // After a re-zero the counter sits at -0.5 mm (below soft min 0). A move to 0 is outward.
  int32_t rz = units::mm_to_usteps(cfg::STOP_BOTTOM_MM_DEFAULT);
  Plan p = plan_move(rz, 0, 455, 0, 24253);
  CHECK_EQ(p.n, 2);
  CHECK_EQ(p.leg[1], 0);
}

TEST(negative_overshoot_treated_as_zero) {
  Plan p = plan_move(0, 100, -5, 0, 24253);
  CHECK_EQ(p.leg[0], 100);
}

RUN_TESTS()
