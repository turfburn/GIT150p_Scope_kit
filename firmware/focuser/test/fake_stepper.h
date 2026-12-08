// Fake IStepper for native tests. Each step() call moves `rate` µsteps toward the target.
// stop() decelerates over `decel` further µsteps (same direction), like the real driver.
#pragma once
#include <cstdlib>
#include <utility>
#include <vector>
#include "focuser.h"

struct FakeStepper : IStepper {
  int32_t pos = 0, tgt = 0;
  bool en = false;
  int32_t rate = 1000000;   // default: a move completes in one step()
  int32_t decel = 0;        // extra µsteps travelled after stop()
  std::vector<int32_t> moves;       // every moveTo target, in order
  std::vector<bool> en_log;         // every enable() call
  int min_seen = 0x7fffffff, max_seen = -0x7fffffff;

  void enable(bool on) override { en = on; en_log.push_back(on); }
  void moveTo(int32_t a) override { tgt = a; moves.push_back(a); legs.push_back({a, slow}); }
  bool running() override { return pos != tgt; }
  void stop() override {
    if (pos == tgt) return;
    int32_t d = tgt > pos ? decel : -decel;
    int32_t stopat = pos + d;
    if ((tgt > pos && stopat > tgt) || (tgt < pos && stopat < tgt)) stopat = tgt;
    tgt = stopat;
  }
  void forceStop() override { tgt = pos; }
  int32_t position() override { return pos; }
  void setPosition(int32_t p) override { pos = tgt = p; }
  bool slow = false;
  std::vector<std::pair<int32_t, bool>> legs;  // (target, slow) for every moveTo
  void setSlow(bool s) override { slow = s; }
  bool hold_speed = false;
  void setHoldSpeed(bool h) override { hold_speed = h; }
  bool ready = true;        // readyToRun() answer (false = driver config not confirmed)
  int ready_calls = 0;
  bool readyToRun() override { ++ready_calls; return ready; }
  void step() {
    if (pos == tgt) return;
    int32_t d = tgt - pos;
    pos += std::abs(d) <= rate ? d : (d > 0 ? rate : -rate);
    if (pos < min_seen) min_seen = pos;
    if (pos > max_seen) max_seen = pos;
  }
};

// Run focuser + stepper until idle (or a step limit). Returns update() calls made.
inline int run_until_idle(Focuser &f, FakeStepper &s, int limit = 100000) {
  int n = 0;
  while (f.isMoving() && n < limit) { s.step(); f.update(); ++n; }
  return n;
}
