// Moonlite focuser serial protocol over the box's USB port (docs/design/moonlite_usb.md), transport-free.
// Frames are ":<cmd>#". Positions are the same Alpaca full steps (AlpacaTarget), so every move still goes
// through Focuser::moveTo: soft limits, inhibits, inward finish. Tests: test/test_moonlite.cpp.
#pragma once
#include <cmath>
#include <cstdint>
#include <string>
#include "alpaca.h"

class MoonliteLink {
 public:
  explicit MoonliteLink(AlpacaTarget &dev) : dev_(dev) {}

  // Feed one received byte. Returns true if the byte belongs to Moonlite (a ':' starts a frame, '#' ends it);
  // false = not ours, the caller treats it as a text command byte. Any reply is appended to `out`.
  bool feed(char c, std::string &out);
  bool inFrame() const { return in_frame_; }

  void setTemperatureC(float c) { temp_c_ = c; }  // NaN = unknown (reported as 0)
  uint32_t frames() const { return frames_; }      // complete frames handled (any command)
  uint32_t syncsIgnored() const { return syncs_ignored_; }
  uint32_t movesRefused() const { return moves_refused_; }

 private:
  void handle(const std::string &cmd, std::string &out);
  AlpacaTarget &dev_;
  std::string buf_;
  bool in_frame_ = false;
  int32_t target_ = -1;  // set by :SN; -1 = none yet (then :GN reports the position)
  float temp_c_ = NAN;
  uint32_t frames_ = 0, syncs_ignored_ = 0, moves_refused_ = 0;
};
