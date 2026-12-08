#include "loaddet.h"

void LoadDetector::reset(uint32_t now_ms) {
  t0_ = now_ms;
  n_ = 0;
  sum_ = 0;
  base_ = 0;
  hits_ = 0;
  tripped_ = false;
  last_ = min_ = 0xFFFF;
  win_n_ = win_i_ = 0;
  win_sum_ = 0;
}

bool LoadDetector::sample(uint16_t sg, uint32_t now_ms) {
  if (tripped_) return true;
  if (sg == 0xFFFF) return false;  // no reading (UART hiccup): neither counts nor resets the run of hits
  if (now_ms - t0_ < c_.warmup_ms) return false;
  // Moving average (window filled after the warm-up, so acceleration readings never enter it).
  uint8_t n = c_.avg_n < 1 ? 1 : (c_.avg_n > kAvgMax ? kAvgMax : c_.avg_n);
  if (win_n_ == n) win_sum_ -= win_[win_i_]; else ++win_n_;
  win_[win_i_] = sg;
  win_sum_ += sg;
  win_i_ = (uint8_t)((win_i_ + 1) % n);
  if (win_n_ < n) return false;
  sg = (uint16_t)((win_sum_ + n / 2) / n);
  last_ = sg;
  if (n_ < c_.baseline_n) {
    sum_ += sg;
    if (++n_ == c_.baseline_n) base_ = (float)sum_ / (float)n_;
    return false;
  }
  if (sg < min_) min_ = sg;
  if (blind()) return false;  // nothing to compare against
  if ((float)sg < c_.frac * base_) {
    if (++hits_ >= c_.consec) tripped_ = true;
  } else {
    hits_ = 0;
  }
  return tripped_;
}
