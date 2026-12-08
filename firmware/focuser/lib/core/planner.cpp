#include "planner.h"
#include "config.h"

// The gap between soft max + overshoot and the top stop is enforced in settings_sanitize().

Plan plan_move(int32_t current, int32_t requested, int32_t overshoot, int32_t soft_min, int32_t soft_max) {
  Plan p;
  int32_t t = requested;
  if (t < soft_min) { t = soft_min; p.clamped = true; }
  if (t > soft_max) { t = soft_max; p.clamped = true; }
  p.target = t;
  if (overshoot < 0) overshoot = 0;
  if (t < current) {
    p.n = 1;
    p.leg[0] = t;
  } else if (t > current) {
    p.n = 2;
    p.leg[0] = t + overshoot;
    p.leg[1] = t;
  }
  return p;
}
