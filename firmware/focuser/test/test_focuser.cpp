#include "check.h"
#include "fake_stepper.h"
#include "focuser.h"

static const int32_t OS = 455, MAXP = 24253;

static Focuser make(FakeStepper &s, int32_t start = 10000) {
  Focuser f(s);
  f.setOvershoot(OS);
  f.setLimits(0, MAXP);
  f.begin(start);
  return f;
}

TEST(boot_driver_off) {
  FakeStepper s;
  Focuser f = make(s);
  CHECK(!s.en);
  CHECK_EQ(f.position(), 10000);
  CHECK(!f.isMoving());
}

TEST(outward_move_ends_inward_and_driver_off) {
  FakeStepper s;
  Focuser f = make(s);
  CHECK(f.moveTo(12000, Source::Alpaca) == MoveResult::Started);
  CHECK(s.en);
  CHECK(f.isMoving());
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 12000);
  CHECK_EQ((int)s.moves.size(), 2);
  CHECK_EQ(s.moves[0], 12000 + OS);
  CHECK_EQ(s.max_seen, 12000 + OS);
  CHECK(!s.en);
  CHECK(!f.unsettled());
}

TEST(is_moving_true_until_final_leg_done) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  f.moveTo(10500, Source::Alpaca);
  bool seen_idle_early = false;
  while (f.isMoving()) {
    s.step();
    f.update();
    if (!f.isMoving() && f.position() != 10500) seen_idle_early = true;
  }
  CHECK(!seen_idle_early);
  CHECK_EQ(f.position(), 10500);
}

TEST(update_reports_finish_once) {
  FakeStepper s;
  Focuser f = make(s);
  f.moveTo(9000, Source::UI);
  s.step();
  CHECK(f.update());
  CHECK(!f.update());
}

TEST(inward_move_single_leg) {
  FakeStepper s;
  Focuser f = make(s);
  f.moveTo(8000, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ((int)s.moves.size(), 1);
  CHECK_EQ(f.position(), 8000);
}

TEST(retarget_mid_move_replans_from_stop_point) {
  FakeStepper s;
  s.rate = 100;
  s.decel = 50;
  Focuser f = make(s);
  f.moveTo(12000, Source::Alpaca);
  for (int i = 0; i < 5; ++i) { s.step(); f.update(); }   // now around 10500, going out
  f.moveTo(11000, Source::Alpaca);                          // still outward from here
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 11000);
  CHECK(s.moves.back() == 11000);
  CHECK(s.moves[s.moves.size() - 2] == 11000 + OS);         // ended inward
  CHECK(!f.unsettled());
}

TEST(halt_mid_outward_leg_marks_unsettled_then_settle_fixes) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  f.moveTo(12000, Source::UI);
  for (int i = 0; i < 3; ++i) { s.step(); f.update(); }
  f.halt();
  run_until_idle(f, s);
  CHECK(f.unsettled());
  int32_t here = f.position();
  CHECK(f.settleInward(Source::UI) == MoveResult::Started);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), here);
  CHECK(!f.unsettled());
}

TEST(hold_out_settles_on_release) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  CHECK(f.holdStart(+1, Source::UI) == MoveResult::Started);
  for (int i = 0; i < 10; ++i) { s.step(); f.update(); }
  f.holdEnd();
  run_until_idle(f, s);
  int32_t stopped = s.moves.back();
  CHECK_EQ(f.position(), stopped);
  CHECK(s.moves[s.moves.size() - 2] == stopped + OS);  // settle: out by overshoot, back in
  CHECK(!f.unsettled());
  CHECK(!s.en);
}

TEST(hold_uses_hold_speed_settle_and_moves_do_not) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  f.holdStart(+1, Source::UI);
  CHECK(s.hold_speed);                    // held drive: the slower hold cruise
  for (int i = 0; i < 10; ++i) { s.step(); f.update(); }
  f.holdEnd();
  run_until_idle(f, s);
  CHECK(!s.hold_speed);                   // the settle legs after release run at normal speed
  f.moveBy(500, Source::UI);
  CHECK(!s.hold_speed);
}

TEST(hold_out_to_limit_settles_too) {
  FakeStepper s;
  Focuser f = make(s, MAXP - 10);
  f.holdStart(+1, Source::UI);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), MAXP);
  CHECK(!f.unsettled());
}

TEST(hold_in_stops_without_settle) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  f.holdStart(-1, Source::UI);
  for (int i = 0; i < 10; ++i) { s.step(); f.update(); }
  f.holdEnd();
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 9000);
  CHECK_EQ((int)s.moves.size(), 1);
  CHECK(!f.unsettled());
}

TEST(battery_inhibit_stops_immediately_and_refuses) {
  FakeStepper s;
  s.rate = 100;
  Focuser f = make(s);
  f.moveTo(12000, Source::Alpaca);
  s.step(); f.update();
  f.setInhibit(INH_BATTERY, true);
  CHECK(!f.isMoving());
  CHECK(!s.en);
  CHECK(f.unsettled());
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Refused);
  CHECK(f.moveTo(9000, Source::UI) == MoveResult::Refused);
}

TEST(boot_inhibit_blocks_all_sources_until_cleared) {
  FakeStepper s;
  Focuser f = make(s);
  f.setInhibit(INH_BOOT, true);
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Refused);
  CHECK(f.moveTo(9000, Source::Pad) == MoveResult::Refused);
  CHECK(f.holdStart(1, Source::UI) == MoveResult::Refused);
  f.setInhibit(INH_BOOT, false);
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Started);
}

TEST(touch_lock_blocks_ui_only) {
  FakeStepper s;
  Focuser f = make(s);
  f.setInhibit(INH_TOUCH_LOCK, true);
  CHECK(f.moveTo(9000, Source::UI) == MoveResult::Refused);
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Started);
}

TEST(touch_lock_lets_pod_move_but_remote_lock_does_not) {
  FakeStepper s;
  Focuser f = make(s);
  f.setInhibit(INH_TOUCH_LOCK, true);
  CHECK(f.moveTo(9000, Source::Pod) == MoveResult::Started);
  f.halt();
  run_until_idle(f, s);
  f.setInhibit(INH_REMOTE, true);
  CHECK(f.moveTo(5000, Source::Pod) == MoveResult::Refused);
}

TEST(rezero_only_when_idle) {
  FakeStepper s;
  s.rate = 10;
  Focuser f = make(s);
  f.moveTo(9000, Source::UI);
  CHECK(!f.rezero(-1516));
  run_until_idle(f, s);
  CHECK(f.rezero(-1516));
  CHECK_EQ(f.position(), -1516);
  CHECK(!s.en);
}

TEST(move_by_uses_pending_target) {
  FakeStepper s;
  Focuser f = make(s);
  CHECK(f.moveBy(152, Source::UI) == MoveResult::Started);  // 50 µm
  run_until_idle(f, s);
  CHECK_EQ(f.position(), 10152);
}

TEST(clamped_result_reported) {
  FakeStepper s;
  Focuser f = make(s);
  CHECK(f.moveTo(99999, Source::UI) == MoveResult::Clamped);
  run_until_idle(f, s);
  CHECK_EQ(f.position(), MAXP);
}

TEST(driver_not_ready_refuses_and_inhibits) {
  FakeStepper s;
  Focuser f = make(s);
  s.ready = false;
  CHECK(f.moveTo(12000, Source::Alpaca) == MoveResult::Refused);
  CHECK(!s.en);                              // coils never enabled
  CHECK(!f.isMoving());
  CHECK(f.inhibits() & INH_NO_DRIVER);       // app's link retry clears it
  CHECK(f.holdStart(+1, Source::UI) == MoveResult::Refused);
  s.ready = true;
  f.setInhibit(INH_NO_DRIVER, false);
  CHECK(f.moveTo(12000, Source::Alpaca) == MoveResult::Started);
}

TEST(ready_checked_once_per_move_not_per_leg) {
  FakeStepper s;
  Focuser f = make(s);
  f.moveTo(12000, Source::UI);               // outward: 2 legs (overshoot, back)
  run_until_idle(f, s);
  CHECK_EQ(s.ready_calls, 1);
}

TEST(remote_lock_blocks_ui_only_and_stop_still_works) {
  FakeStepper s;
  Focuser f = make(s);
  f.setInhibit(INH_REMOTE, true);
  CHECK(f.moveTo(9000, Source::UI) == MoveResult::Refused);
  CHECK(f.holdStart(-1, Source::UI) == MoveResult::Refused);
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Started);
  CHECK(f.lastSource() == Source::Alpaca);
  f.halt();                                   // STOP is never refused
  run_until_idle(f, s);
  CHECK(!f.isMoving());
}

TEST(batt_sense_inhibit_is_hard) {
  FakeStepper s;
  Focuser f = make(s);
  CHECK(f.moveTo(20000, Source::Alpaca) == MoveResult::Started);
  s.step();
  f.setInhibit(INH_BATT_SENSE, true);        // stops a move at once, like the other hard inhibits
  CHECK(!f.isMoving());
  CHECK(f.moveTo(9000, Source::Alpaca) == MoveResult::Refused);
}

RUN_TESTS()
