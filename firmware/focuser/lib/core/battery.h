// Pack voltage from the IO9 divider: filtering, warn level, mandatory cut-off.
// CLAUDE.md: low-battery cut-off is mandatory until a pack protection board is confirmed (U9).
#pragma once
#include <cstdint>

enum class BattState : uint8_t { Absent, Ok, Warn, Cutoff };

class Battery {
 public:
  void setCalibration(float gain, float offset_v) { gain_ = gain; offset_ = offset_v; }
  // adc_mv: calibrated pin millivolts (analogReadMilliVolts). moving: motor running (load sag).
  // Returns the state after this sample. Cutoff latches until reset() (power cycle / pack swap).
  BattState update(uint32_t adc_mv, bool moving, uint32_t now_ms);
  void reset();
  float volts() const { return v_; }
  int percent() const;          // STANDIN(D15): linear 6.0-8.4 V
  BattState state() const { return st_; }

 private:
  float gain_ = 1.0f, offset_ = 0.0f;
  float v_ = 0.0f;
  bool primed_ = false;
  BattState st_ = BattState::Absent;
  uint32_t low_since_ = 0;
  bool low_timing_ = false;
};
