// Move planner: every move finishes with an INWARD (decreasing) leg.
//  - target below current: one leg straight to target (already inward).
//  - target above current: leg 1 out to target + overshoot, leg 2 back in to target.
//  - target == current: no legs.
// The target is clamped to the soft limits. The overshoot excursion may go above SOFT_MAX by at
// most the overshoot; settings_sanitize() keeps that inside the top stop, so
// targets at the soft max still end inward.
#pragma once
#include <cstdint>

struct Plan {
  int n = 0;            // number of legs (0, 1 or 2)
  int32_t leg[2] = {0, 0};
  int32_t target = 0;   // clamped final position
  bool clamped = false; // the requested target was outside the soft limits
};

Plan plan_move(int32_t current, int32_t requested, int32_t overshoot, int32_t soft_min, int32_t soft_max);
