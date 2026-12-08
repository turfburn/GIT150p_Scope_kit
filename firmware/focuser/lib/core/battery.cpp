#include "battery.h"
#include "config.h"

// STANDIN(D14): hard floor while the motor runs (load sag makes the normal cut-off unreliable then).
static constexpr float FLOOR_MOVING_V = 5.6f;

void Battery::reset() {
  primed_ = false;
  st_ = BattState::Absent;
  low_timing_ = false;
}

BattState Battery::update(uint32_t adc_mv, bool moving, uint32_t now_ms) {
  float raw = (float)(adc_mv * cfg::DIVIDER_RATIO / 1000.0) * gain_ + offset_;
  // EMA, about 8 samples. Prime on the first reading so start-up isn't a slow ramp.
  v_ = primed_ ? v_ + (raw - v_) * 0.125f : raw;
  primed_ = true;

  if (st_ == BattState::Cutoff) return st_;  // latched
  // A pack that was there and collapses under the motor is a cut-off, not "absent".
  if (moving && st_ != BattState::Absent && raw < FLOOR_MOVING_V) { st_ = BattState::Cutoff; return st_; }
  if (v_ < cfg::BATT_ABSENT_V) { st_ = BattState::Absent; low_timing_ = false; return st_; }

  if (moving) {
    if (raw < FLOOR_MOVING_V) st_ = BattState::Cutoff;  // unfiltered: act now
    return st_;                                         // the timed cut-off is judged at rest
  }
  if (v_ < cfg::BATT_CUTOFF_V) {
    if (!low_timing_) { low_timing_ = true; low_since_ = now_ms; }
    if (now_ms - low_since_ >= cfg::BATT_CUTOFF_HOLD_MS) { st_ = BattState::Cutoff; return st_; }
  } else {
    low_timing_ = false;
  }
  if (st_ == BattState::Warn) {
    if (v_ > cfg::BATT_WARN_V + cfg::BATT_HYST_V) st_ = BattState::Ok;
  } else if (v_ < cfg::BATT_WARN_V) {
    st_ = BattState::Warn;
  } else {
    st_ = BattState::Ok;
  }
  return st_;
}

int Battery::percent() const {
  if (st_ == BattState::Absent) return -1;
  float f = (v_ - (float)cfg::BATT_EMPTY_V) / (float)(cfg::BATT_FULL_V - cfg::BATT_EMPTY_V);
  if (f < 0) f = 0;
  if (f > 1) f = 1;
  return (int)(f * 100.0f + 0.5f);
}
