// Button pod logic: debounce, slew hold time, tap vs hold, STOP, stuck keys, detect/loss, encoder.
#include <string>
#include "check.h"
#include "config.h"
#include "pod.h"

using namespace pod;

// Knob detents are logged in raw encoder direction (undoing POD_ENC_INVERT), so the expectations below hold
// whichever way the knob is configured.
static int raw(int d) { return cfg::POD_ENC_INVERT ? -d : d; }
struct Rec : PodSink {
  std::string log;
  void podSlew(char d) override { log += std::string("slew") + d + " "; }
  void podSlewStop() override { log += "slewstop "; }
  void podJog(int d) override { log += d > 0 ? "jog+ " : "jog- "; }
  void podHoldStart(int d) override { log += d > 0 ? "hold+ " : "hold- "; }
  void podHoldEnd() override { log += "holdend "; }
  void podStop() override { log += "stop "; }
  void podRate(int d) override { log += raw(d) > 0 ? "rate+ " : "rate- "; }
  void podStepSize(int d) override { log += raw(d) > 0 ? "step+ " : "step- "; }
  void podKnobLong() override { log += "long "; }
  void podMenuTurn(int d) override { log += raw(d) > 0 ? "menu+ " : "menu- "; }
  void podMenuClick() override { log += "click "; }
  void podKnobFocus(int d) override { log += raw(d) > 0 ? "kf+ " : "kf- "; }
};

// Bench of one pod polled every 5 ms. `held` = keys pressed (bits), `ab` = encoder pin levels (bit0 A, bit1 B).
struct Bench {
  Pod p;
  Rec r;
  uint32_t t = 0;
  uint16_t held = 0;
  uint8_t ab = 3;
  Bench() { p.reset(); poll(); }
  uint16_t gpio() const { return (uint16_t)(~held & 0xFFFF & ~ENC) | (uint16_t)(ab << ENC_A); }
  void poll(uint16_t intf = 0, uint16_t intcap = 0xFFFF) {
    PodSample s;
    s.gpio = gpio();
    s.intf = intf;
    s.intcap = intcap;
    p.update(s, t, r);
  }
  void run(uint32_t ms) { for (uint32_t e = 0; e < ms; e += cfg::POD_POLL_MS) { t += cfg::POD_POLL_MS; poll(); } }
  void press(uint8_t b, uint32_t ms) { held |= pmask(b); run(ms); }
  void release(uint8_t b, uint32_t ms = 30) { held &= (uint16_t)~pmask(b); run(ms); }
  // One encoder step to state `to`, seen directly by the poll.
  void enc(uint8_t to) { ab = to; t += cfg::POD_POLL_MS; poll(); }
};

TEST(pod_focus_tap_is_one_jog_on_release) {
  Bench b;
  b.press(OUT, 100);
  CHECK_STR(b.r.log, "");
  b.release(OUT);
  CHECK_STR(b.r.log, "jog+ ");
  b.press(IN, 100);
  b.release(IN);
  CHECK_STR(b.r.log, "jog+ jog- ");
}

TEST(pod_focus_hold_drives_then_ends) {
  Bench b;
  b.press(IN, cfg::POD_HOLD_MS + 50);
  CHECK_STR(b.r.log, "hold- ");
  b.run(2000);
  b.release(IN);
  CHECK_STR(b.r.log, "hold- holdend ");
}

TEST(pod_bounce_shorter_than_debounce_does_nothing) {
  Bench b;
  b.held = pmask(OUT);
  b.t += 5; b.poll();      // one poll pressed (5 ms) ...
  b.held = 0;
  b.run(50);               // ... then open again
  CHECK_STR(b.r.log, "");
}

TEST(pod_slew_needs_hold_time) {
  Bench b;
  b.press(N, 30);          // debounce 10 + 20 ms: too short
  b.release(N);
  CHECK_STR(b.r.log, "");
  b.press(E, 100);
  CHECK_STR(b.r.log, "slewE ");
  b.release(E);
  CHECK_STR(b.r.log, "slewE slewstop ");
}

TEST(pod_second_slew_direction_ignored) {
  Bench b;
  b.press(N, 100);
  b.press(W, 100);
  b.release(W);
  CHECK_STR(b.r.log, "slewN ");
  b.release(N);
  CHECK_STR(b.r.log, "slewN slewstop ");
}

TEST(pod_stop_ends_everything_and_held_keys_stay_dead) {
  Bench b;
  b.press(S, 100);
  b.press(OUT, cfg::POD_HOLD_MS + 50);
  CHECK_STR(b.r.log, "slewS hold+ ");
  b.press(STOP, 30);
  CHECK_STR(b.r.log, "slewS hold+ stop ");
  b.run(1000);             // S and OUT still held: nothing restarts
  b.release(S);
  b.release(OUT);          // no jog on release either
  b.release(STOP);
  CHECK_STR(b.r.log, "slewS hold+ stop ");
  b.press(OUT, 50);        // fresh press works again
  b.release(OUT);
  CHECK_STR(b.r.log, "slewS hold+ stop jog+ ");
}

TEST(pod_stuck_key_cut_off_and_flagged) {
  Bench b;
  b.press(W, cfg::POD_MAX_PRESS_MS + 100);
  CHECK_STR(b.r.log, "slewW slewstop ");
  CHECK(b.p.stuck());
  b.run(5000);
  CHECK_STR(b.r.log, "slewW slewstop ");
  b.release(W);
  CHECK(!b.p.stuck());
  CHECK_STR(b.r.log, "slewW slewstop ");
}

TEST(pod_key_held_at_detect_ignored_until_released) {
  Pod p;
  Rec r;
  p.reset();
  PodSample s;
  s.gpio = (uint16_t)~pmask(IN);
  for (uint32_t t = 0; t < 2000; t += 5) p.update(s, t, r);
  CHECK_STR(r.log, "");
  s.gpio = 0xFFFF;
  for (uint32_t t = 2000; t < 2100; t += 5) p.update(s, t, r);
  CHECK_STR(r.log, "");
  s.gpio = (uint16_t)~pmask(IN);
  for (uint32_t t = 2100; t < 2200; t += 5) p.update(s, t, r);
  s.gpio = 0xFFFF;
  for (uint32_t t = 2200; t < 2300; t += 5) p.update(s, t, r);
  CHECK_STR(r.log, "jog- ");
}

TEST(pod_lost_ends_slew_and_hold) {
  Bench b;
  b.press(N, 100);
  b.press(IN, cfg::POD_HOLD_MS + 50);
  b.p.lost(b.r);
  CHECK_STR(b.r.log, "slewN hold- slewstop holdend ");
  b.p.reset();
  b.poll();                // re-detected with keys still held: ignored
  b.run(1000);
  CHECK_STR(b.r.log, "slewN hold- slewstop holdend ");
}

TEST(pod_encoder_full_cycle_per_detent) {
  Bench b;
  // 11 -> 10 -> 00 -> 01 -> 11 counts +1 (Gray order), then back the other way.
  b.enc(2); b.enc(0); b.enc(1); b.enc(3);
  CHECK_STR(b.r.log, "rate+ ");
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  CHECK_STR(b.r.log, "rate+ rate- ");
  CHECK_EQ(b.p.encoderCount(), 0);
}

TEST(pod_encoder_missed_edge_still_counts_and_bounce_cancels) {
  Bench b;
  b.enc(1); b.enc(0); b.enc(3);   // 0 -> 3 is a skipped state: two valid steps + one invalid: still counts
  CHECK_STR(b.r.log, "rate- ");
  b.enc(1); b.enc(3);             // bounce at the detent: +1 -1, no count
  CHECK_STR(b.r.log, "rate- ");
}

TEST(pod_encoder_edge_between_polls_from_intcap) {
  Bench b;
  // Between two polls the knob went 11 -> 01 -> 00; the chip latched 01 at the first change.
  b.ab = 0; b.t += 5; b.poll(ENC, (uint16_t)(0xFFFF & ~ENC) | (uint16_t)(1 << ENC_A));
  b.enc(2); b.enc(3);
  CHECK_STR(b.r.log, "rate- ");
}

TEST(pod_push_switches_knob_to_focus_step) {
  Bench b;
  CHECK(!b.p.knobFocus());
  b.press(PUSH, 30);
  b.release(PUSH);
  CHECK(b.p.knobFocus());
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  CHECK_STR(b.r.log, "step- ");
  b.press(PUSH, 30);
  b.release(PUSH);
  CHECK(!b.p.knobFocus());
}

TEST(pod_long_push_opens_menu_without_switching_mode) {
  Bench b;
  b.press(PUSH, cfg::POD_LONG_MS + 50);
  CHECK_STR(b.r.log, "long ");      // fires while still held
  b.release(PUSH);
  CHECK_STR(b.r.log, "long ");      // release after a long push does nothing
  CHECK(!b.p.knobFocus());
}

TEST(pod_menu_routes_knob_turns_and_clicks) {
  Bench b;
  b.p.setMenu(true);
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  b.press(PUSH, 30);
  b.release(PUSH);
  CHECK_STR(b.r.log, "menu- click ");
  CHECK(!b.p.knobFocus());          // a click in the menu isn't a mode switch
  b.press(PUSH, cfg::POD_LONG_MS + 10);
  b.release(PUSH);
  CHECK_STR(b.r.log, "menu- click long ");
  b.p.setMenu(false);
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  CHECK_STR(b.r.log, "menu- click long rate- ");
}

TEST(pod_activity_counts_edges_and_detents) {
  Bench b;
  const uint32_t a0 = b.p.activity();
  b.press(OUT, 30);
  b.release(OUT);
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  CHECK_EQ((int)(b.p.activity() - a0), 3);  // down, up, one detent
}

TEST(pod_knob_drive_mode_moves_focus_and_push_does_not_switch) {
  Bench b;
  b.p.setKnobDrive(true);
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  b.press(PUSH, 30);
  b.release(PUSH);
  CHECK(!b.p.knobFocus());               // short push is not a rate/step switch in FOCUS mode
  b.p.setMenu(true);                     // the menu still wins
  b.enc(1); b.enc(0); b.enc(2); b.enc(3);
  const std::string one = b.r.log;
  CHECK(one.find("kf") != std::string::npos);
  CHECK(one.find("menu") != std::string::npos);
  CHECK(one.find("rate") == std::string::npos && one.find("step") == std::string::npos);
}

RUN_TESTS()
