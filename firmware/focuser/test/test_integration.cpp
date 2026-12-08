// End to end on the laptop: Alpaca HTTP-level requests -> router -> AlpacaFocuser -> Focuser ->
// planner -> fake stepper. Checks what SharpCap would see during an autofocus-style run.
#include <cstdio>
#include <string>
#include "alpaca.h"
#include "check.h"
#include "config.h"
#include "fake_stepper.h"
#include "units.h"

struct Rig {
  FakeStepper s;
  Focuser f{s};
  int32_t zero = units::mm_to_usteps(cfg::STOP_BOTTOM_MM_DEFAULT);
  AlpacaFocuser dev{f, zero};
  AlpacaServerInfo info;
  uint32_t tid = 0;
  Rig(int32_t start_us) {
    s.rate = 200;  // µsteps per update: moves take many polls, like real time
    f.setLimits(units::mm_to_usteps(cfg::SOFT_MIN_MM_DEFAULT), units::mm_to_usteps(cfg::SOFT_MAX_MM_DEFAULT));
    f.setOvershoot(units::um_to_usteps(cfg::OVERSHOOT_UM_DEFAULT));
    f.begin(start_us);
    info.version = cfg::FW_VERSION;
  }
  AlpacaResp get(const std::string &m) { return alpaca_handle("GET", "/api/v1/focuser/0/" + m, {}, dev, info, tid); }
  AlpacaResp put(const std::string &m, Params p) { return alpaca_handle("PUT", "/api/v1/focuser/0/" + m, p, dev, info, tid); }
  long value(const std::string &m) {
    std::string b = get(m).body;
    size_t i = b.find("\"Value\":");
    return i == std::string::npos ? -999999 : std::atol(b.c_str() + i + 8);
  }
  bool moving() { return get("ismoving").body.find("\"Value\":true") != std::string::npos; }
  // Poll like a client: one stepper tick + one focuser update per poll.
  int settle_polls(int limit = 100000) {
    int n = 0;
    while (moving() && n < limit) { s.step(); f.update(); ++n; }
    return n;
  }
};

TEST(sharpcap_style_vcurve_every_point_ends_inward) {
  Rig r(units::mm_to_usteps(5.0));
  r.put("connected", {{"Connected", "true"}});
  long maxstep = r.value("maxstep");
  CHECK_EQ(maxstep, (long)((units::mm_to_usteps(cfg::SOFT_MAX_MM_DEFAULT) - r.zero) / cfg::ALPACA_USTEPS_PER_STEP));
  // A V-curve: start inside, step outward through focus, then come back to the best point.
  long base = r.value("position");
  long pts[] = {base - 600, base - 300, base, base + 300, base + 600, base + 150};
  for (long p : pts) {
    size_t before = r.s.moves.size();
    auto resp = r.put("move", {{"Position", std::to_string(p)}});
    CHECK_CONTAINS(resp.body, "\"ErrorNumber\":0");
    CHECK(r.moving());
    r.settle_polls();
    CHECK_EQ(r.value("position"), p);
    // The last commanded leg of this move must be inward (lower than the leg before it, or the start).
    size_t after = r.s.moves.size();
    CHECK(after > before);
    int32_t last = r.s.moves.back();
    int32_t prev = after - before >= 2 ? r.s.moves[after - 2] : last + 1;
    CHECK(last < prev);
  }
  CHECK(!r.f.unsettled());
  CHECK(!r.s.en);  // driver off at rest
}

TEST(halt_during_move_reports_position_and_unsettled) {
  Rig r(units::mm_to_usteps(4.0));
  r.put("connected", {{"Connected", "true"}});
  r.put("move", {{"Position", std::to_string(r.value("position") + 100)}});  // 100 full steps, ~0.5 mm
  for (int i = 0; i < 3; ++i) { r.s.step(); r.f.update(); }
  CHECK_CONTAINS(r.put("halt", {}).body, "\"ErrorNumber\":0");
  r.settle_polls();
  CHECK(!r.moving());
  CHECK(r.f.unsettled());
  long p = r.value("position");
  CHECK(p > 0);
}

TEST(battery_cutoff_refuses_alpaca_move_with_reason) {
  Rig r(units::mm_to_usteps(4.0));
  r.put("connected", {{"Connected", "true"}});
  r.f.setInhibit(INH_BATTERY, true);
  auto resp = r.put("move", {{"Position", "1000"}});
  CHECK_CONTAINS(resp.body, "\"ErrorNumber\":1035");  // 0x40B invalid operation
  CHECK_CONTAINS(resp.body, "battery");
}

TEST(boot_prompt_blocks_alpaca_until_answered) {
  Rig r(units::mm_to_usteps(4.0));
  r.put("connected", {{"Connected", "true"}});
  r.f.setInhibit(INH_BOOT, true);
  CHECK_CONTAINS(r.put("move", {{"Position", "1000"}}).body, "re-zero");
  r.f.setInhibit(INH_BOOT, false);
  CHECK_CONTAINS(r.put("move", {{"Position", "1000"}}).body, "\"ErrorNumber\":0");
}

TEST(rezero_then_alpaca_zero_is_bottom_stop) {
  Rig r(units::mm_to_usteps(4.0));
  r.put("connected", {{"Connected", "true"}});
  CHECK(r.f.rezero(r.zero));
  CHECK_EQ(r.value("position"), 0L);  // bottom stop
  // The soft min (0.0 mm CAD) is 0.5 mm above the stop.
  r.put("move", {{"Position", "0"}});
  r.settle_polls();
  CHECK_EQ(r.f.position(), units::mm_to_usteps(cfg::SOFT_MIN_MM_DEFAULT));  // clamped to soft min
}

TEST(retarget_while_moving_still_ends_inward) {
  Rig r(units::mm_to_usteps(4.0));
  r.put("connected", {{"Connected", "true"}});
  long p0 = r.value("position");
  r.put("move", {{"Position", std::to_string(p0 + 2000)}});
  for (int i = 0; i < 4; ++i) { r.s.step(); r.f.update(); }
  r.put("move", {{"Position", std::to_string(p0 + 1200)}});
  r.settle_polls();
  CHECK_EQ(r.value("position"), p0 + 1200);
  CHECK(r.s.moves.back() < r.s.moves[r.s.moves.size() - 2]);
  CHECK(!r.f.unsettled());
}

RUN_TESTS()
