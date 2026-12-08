// Load detector on the TMC2209's StallGuard reading (SG_RESULT: high = light load, low = heavy load).
// Learns a baseline from the first samples of a run segment, then trips when the reading stays below a
// fraction of that baseline for several samples in a row. Relative, not absolute, because SG_RESULT depends
// on speed, current and temperature. One class, two uses with different settings:
//   - auto-zero probe: slow, reduced current, sensitive (cfg::PROBE_*), only during the probe routine;
//   - jam limit in normal running: coarse (cfg::JAM_*), checked only at cruise speed, where SG is steady.
// Pure C++; tests in test/test_loaddet.cpp.
#pragma once
#include <cstdint>

struct LoadDetCfg {
  uint32_t warmup_ms = 0;    // ignore samples this long after reset (acceleration, settling)
  uint16_t baseline_n = 3;   // samples averaged into the baseline
  float frac = 0.5f;         // trip when sg < frac * baseline ...
  uint8_t consec = 2;        // ... for this many samples in a row
  uint8_t avg_n = 1;         // moving average over this many readings before anything else (1 = raw). The probe
                             // sets it to one electrical cycle (4 full steps): at low speed SG ripples ~2:1 with
                             // rotor position, and the raw dips tripped the 50 % threshold (11-19 bench).
};

class LoadDetector {
 public:
  void setConfig(const LoadDetCfg &c) { c_ = c; }
  void reset(uint32_t now_ms);
  // Feed one reading. 0xFFFF (no reading) is ignored. Returns true once tripped (latched until reset).
  bool sample(uint16_t sg, uint32_t now_ms);
  bool tripped() const { return tripped_; }
  bool ready() const { return n_ >= c_.baseline_n; }   // baseline learned
  bool blind() const { return ready() && base_ < 1.0f; } // baseline ~0: SG gives nothing at this speed/current
  float baseline() const { return base_; }
  uint16_t lastSg() const { return last_; }               // last averaged reading
  uint16_t minSg() const { return min_; }               // lowest reading since the baseline was learned

 private:
  LoadDetCfg c_{};
  uint32_t t0_ = 0;
  uint16_t n_ = 0, last_ = 0xFFFF, min_ = 0xFFFF;
  uint32_t sum_ = 0;
  static constexpr uint8_t kAvgMax = 16;
  uint16_t win_[kAvgMax] = {};
  uint8_t win_n_ = 0, win_i_ = 0;
  uint32_t win_sum_ = 0;
  float base_ = 0;
  uint8_t hits_ = 0;
  bool tripped_ = false;
};
