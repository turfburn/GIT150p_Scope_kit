#include "moonlite.h"
#include "check.h"
#include "config.h"
#include "fake_stepper.h"
#include "focuser.h"
#include "units.h"

namespace {

struct FakeTarget : AlpacaTarget {
  bool moving = false;
  int32_t pos = 0x0123, maxstep = 2936;
  int move_rc = 0;
  int32_t last_move = -1;
  int moves = 0, halts = 0;
  bool connected() const override { return true; }
  void setConnected(bool) override {}
  bool isMoving() override { return moving; }
  int32_t position() override { return pos; }
  int32_t maxStep() override { return maxstep; }
  int32_t maxIncrement() override { return maxstep; }
  double stepSizeUm() override { return 5.28; }
  int move(int32_t p) override { last_move = p; ++moves; return move_rc; }
  int halt() override { ++halts; return 0; }
  std::string refusedReason() override { return "no"; }
};

// Feed a whole string; returns every reply.
std::string send(MoonliteLink &m, const std::string &s) {
  std::string out;
  for (char c : s) m.feed(c, out);
  return out;
}

}  // namespace

TEST(getters) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":GP#"), "0123#");
  CHECK_STR(send(m, ":GN#"), "0123#");  // no target yet: the position
  CHECK_STR(send(m, ":GI#"), "00#");
  t.moving = true;
  CHECK_STR(send(m, ":GI#"), "01#");
  CHECK_STR(send(m, ":GV#"), "10#");
  CHECK_STR(send(m, ":GH#"), "00#");
  CHECK_STR(send(m, ":GD#"), "02#");
  CHECK_STR(send(m, ":GC#"), "00#");
  CHECK_STR(send(m, ":GB#"), "00#");
  CHECK_EQ(m.frames(), 9u);
}

TEST(set_target_and_go) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":SN0A1F#"), "");
  CHECK_STR(send(m, ":GN#"), "0A1F#");
  CHECK_EQ(t.moves, 0);  // SN alone doesn't move
  CHECK_STR(send(m, ":FG#"), "");
  CHECK_EQ(t.last_move, 0x0A1F);
  CHECK_STR(send(m, ":sn00ff#"), "");  // lower-case op isn't Moonlite: ignored
  CHECK_STR(send(m, ":SN00ff#"), "");  // lower-case hex digits are fine
  CHECK_STR(send(m, ":GN#"), "00FF#");
}

TEST(target_clamped_to_maxstep) {
  FakeTarget t;
  MoonliteLink m(t);
  send(m, ":SNFFFF#:FG#");
  CHECK_EQ(t.last_move, 2936);
  CHECK_STR(send(m, ":GN#"), "0B78#");
}

TEST(bad_hex_ignored) {
  FakeTarget t;
  MoonliteLink m(t);
  send(m, ":SN12G4#");
  send(m, ":SN#");
  send(m, ":SN123456#");
  CHECK_STR(send(m, ":GN#"), "0123#");
  send(m, ":FG#");
  CHECK_EQ(t.moves, 0);  // no valid target, nothing to go to
}

TEST(halt) {
  FakeTarget t;
  MoonliteLink m(t);
  send(m, ":FQ#");
  CHECK_EQ(t.halts, 1);
}

TEST(sync_is_ignored) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":SP0000#"), "");
  CHECK_EQ(m.syncsIgnored(), 1u);
  CHECK_STR(send(m, ":GP#"), "0123#");
  CHECK_EQ(t.moves, 0);
}

TEST(refused_move_counted) {
  FakeTarget t;
  t.move_rc = 0x40B;
  MoonliteLink m(t);
  send(m, ":SN0100#:FG#");
  CHECK_EQ(m.movesRefused(), 1u);
}

TEST(temperature) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":GT#"), "0000#");  // unknown
  m.setTemperatureC(21.3f);
  CHECK_STR(send(m, ":GT#"), "002B#");  // 42.6 half-degrees -> 43
  m.setTemperatureC(-5.0f);
  CHECK_STR(send(m, ":GT#"), "FFF6#");  // -10 half-degrees, two's complement
}

TEST(quiet_commands) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":SF#:SH#:SD02#:SC00#:+#:-#:PO00#:C#:PH#:XYZ#"), "");
  CHECK_EQ(t.moves, 0);
  CHECK_EQ(t.halts, 0);
}

TEST(byte_ownership) {
  FakeTarget t;
  MoonliteLink m(t);
  std::string out;
  CHECK(!m.feed('a', out));   // text-command bytes are not ours
  CHECK(!m.feed('\n', out));
  CHECK(m.feed(':', out));
  CHECK(m.inFrame());
  CHECK(m.feed('G', out));
  CHECK(m.feed('\r', out));   // ignored inside a frame
  CHECK(m.feed('P', out));
  CHECK(m.feed('#', out));
  CHECK(!m.inFrame());
  CHECK_STR(out, "0123#");
}

TEST(broken_frames) {
  FakeTarget t;
  MoonliteLink m(t);
  CHECK_STR(send(m, ":GP:GP#"), "0123#");  // a new ':' restarts
  CHECK_STR(send(m, ":0123456789ABCDEFGHIJ"), "");  // too long: dropped
  CHECK(!m.inFrame());
  CHECK_STR(send(m, "#"), "");               // a lone '#' outside a frame is not ours
  CHECK_STR(send(m, ":GP#"), "0123#");       // and the link still works
}

// Through the real adapter and Focuser: every Moonlite move still finishes inward.
TEST(real_focuser_inward_finish) {
  units::set_mm_per_turn(cfg::MM_PER_TURN_DEFAULT);
  FakeStepper st;
  Focuser f(st);
  f.begin(0);
  f.setLimits(units::mm_to_usteps(0.0), units::mm_to_usteps(15.0));
  f.setOvershoot(units::um_to_usteps(150));
  AlpacaFocuser a(f, units::mm_to_usteps(-0.5));
  MoonliteLink m(a);
  send(m, ":SN0200#:FG#");
  run_until_idle(f, st);
  CHECK_STR(send(m, ":GP#"), "0200#");
  // Outward move: overshoots past the target, then finishes inward.
  st.max_seen = -0x7fffffff;
  send(m, ":SN0300#:FG#");
  run_until_idle(f, st);
  CHECK_STR(send(m, ":GP#"), "0300#");
  CHECK(st.max_seen > units::mm_to_usteps(-0.5) + 0x300 * cfg::ALPACA_USTEPS_PER_STEP);
  CHECK(!f.unsettled());
}

RUN_TESTS()
