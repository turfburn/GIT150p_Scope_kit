#include "alpaca.h"
#include "check.h"
#include "config.h"
#include "units.h"
#include "focuser.h"

namespace {

struct FakeTarget : AlpacaTarget {
  bool conn = true, moving = false;
  int32_t pos = 100, maxstep = 2000;
  int move_rc = 0;
  int32_t last_move = -1;
  int halts = 0;
  std::string reason = "because";
  bool connected() const override { return conn; }
  void setConnected(bool on) override { conn = on; }
  bool isMoving() override { return moving; }
  int32_t position() override { return pos; }
  int32_t maxStep() override { return maxstep; }
  int32_t maxIncrement() override { return maxstep; }
  double stepSizeUm() override { return 0.33; }
  int move(int32_t p) override { last_move = p; return move_rc; }
  int halt() override { ++halts; return 0; }
  std::string refusedReason() override { return reason; }
};

struct Fx {
  FakeTarget t;
  AlpacaServerInfo info;
  uint32_t tid = 0;
  Fx() { info.version = "9.9"; info.unique_id = "abc-123"; }
  AlpacaResp call(const char *method, const char *path, Params p = {}) {
    return alpaca_handle(method, path, p, t, info, tid);
  }
  AlpacaResp get(const char *member, Params p = {}) {
    return call("GET", (std::string("/api/v1/focuser/0/") + member).c_str(), p);
  }
  AlpacaResp put(const char *member, Params p = {}) {
    return call("PUT", (std::string("/api/v1/focuser/0/") + member).c_str(), p);
  }
};

const char *TAIL = "\"ClientTransactionID\":0,\"ServerTransactionID\":1,\"ErrorNumber\":0,\"ErrorMessage\":\"\"}";

std::string val(const std::string &v) { return "{\"Value\":" + v + "," + TAIL; }

}  // namespace

TEST(focuser_getters) {
  Fx f;
  CHECK_STR(f.get("absolute").body, val("true"));
  f.tid = 0; CHECK_STR(f.get("ismoving").body, val("false"));
  f.t.moving = true;
  f.tid = 0; CHECK_STR(f.get("ismoving").body, val("true"));
  f.tid = 0; CHECK_STR(f.get("maxincrement").body, val("2000"));
  f.tid = 0; CHECK_STR(f.get("maxstep").body, val("2000"));
  f.tid = 0; CHECK_STR(f.get("position").body, val("100"));
  f.tid = 0; CHECK_STR(f.get("stepsize").body, val("0.330000"));
  f.tid = 0; CHECK_STR(f.get("tempcomp").body, val("false"));
  f.tid = 0; CHECK_STR(f.get("tempcompavailable").body, val("false"));
  AlpacaResp r = f.get("position");
  CHECK_EQ(r.http, 200);
  CHECK_STR(r.content_type, "application/json");
}

TEST(temperature_not_implemented) {
  Fx f;
  AlpacaResp r = f.get("temperature");
  CHECK_EQ(r.http, 200);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1024");
  CHECK(r.body.find("\"Value\"") == std::string::npos);
}

TEST(common_members) {
  Fx f;
  CHECK_STR(f.get("interfaceversion").body, val("3"));
  f.tid = 0; CHECK_STR(f.get("driverversion").body, val("\"9.9\""));
  f.tid = 0; CHECK_STR(f.get("name").body, val("\"ScopeFocuser\""));
  f.tid = 0; CHECK_STR(f.get("supportedactions").body, val("[]"));
  CHECK_CONTAINS(f.get("description").body, "\"Value\":\"");
  CHECK_CONTAINS(f.get("driverinfo").body, "9.9");
  const char *cmds[] = {"action", "commandblind", "commandbool", "commandstring"};
  for (const char *c : cmds) {
    AlpacaResp r = f.put(c);
    CHECK_EQ(r.http, 200);
    CHECK_CONTAINS(r.body, "\"ErrorNumber\":1024");
  }
}

TEST(connected_get_put) {
  Fx f;
  f.t.conn = false;
  CHECK_STR(f.get("connected").body, val("false"));
  AlpacaResp r = f.put("connected", {{"Connected", "True"}});
  CHECK(f.t.conn);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":0");
  CHECK(r.body.find("\"Value\"") == std::string::npos);
  f.put("connected", {{"connected", "FALSE"}});
  CHECK(!f.t.conn);
  r = f.put("connected", {{"Connected", "maybe"}});
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1025");
  r = f.put("connected");
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1025");
  CHECK_EQ(r.http, 200);
}

TEST(tempcomp_put) {
  Fx f;
  CHECK_CONTAINS(f.put("tempcomp", {{"TempComp", "false"}}).body, "\"ErrorNumber\":0");
  CHECK_CONTAINS(f.put("tempcomp", {{"TempComp", "true"}}).body, "\"ErrorNumber\":1024");
  CHECK_CONTAINS(f.put("tempcomp", {{"TempComp", "x"}}).body, "\"ErrorNumber\":1025");
}

TEST(move_ok_and_halt) {
  Fx f;
  AlpacaResp r = f.put("move", {{"Position", "1500"}});
  CHECK_EQ(f.t.last_move, 1500);
  CHECK_STR(r.body, "{\"ClientTransactionID\":0,\"ServerTransactionID\":1,\"ErrorNumber\":0,\"ErrorMessage\":\"\"}");
  f.put("move", {{"POSITION", "0"}});
  CHECK_EQ(f.t.last_move, 0);
  f.put("move", {{"position", "2000"}});
  CHECK_EQ(f.t.last_move, 2000);
  r = f.put("halt");
  CHECK_EQ(f.t.halts, 1);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":0");
}

TEST(move_invalid_position) {
  Fx f;
  f.t.last_move = -7;
  const char *bad[] = {"abc", "12.5", "", "-1", "2001", "99999999999", "1e3"};
  for (const char *b : bad) {
    AlpacaResp r = f.put("move", {{"Position", b}});
    CHECK_EQ(r.http, 200);
    CHECK_CONTAINS(r.body, "\"ErrorNumber\":1025");
  }
  CHECK_CONTAINS(f.put("move").body, "\"ErrorNumber\":1025");
  CHECK_EQ(f.t.last_move, -7);
}

TEST(move_refused) {
  Fx f;
  f.t.move_rc = 0x40B;
  f.t.reason = "battery cut-off";
  AlpacaResp r = f.put("move", {{"Position", "10"}});
  CHECK_EQ(r.http, 200);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1035");
  CHECK_CONTAINS(r.body, "\"ErrorMessage\":\"battery cut-off\"");
}

TEST(not_connected) {
  Fx f;
  f.t.conn = false;
  AlpacaResp r = f.put("move", {{"Position", "10"}});
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1031");
  CHECK_EQ(f.t.last_move, -1);
  r = f.put("halt");
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1031");
  CHECK_EQ(f.t.halts, 0);
  CHECK_CONTAINS(f.get("position").body, "\"Value\":100");
}

TEST(transaction_ids) {
  Fx f;
  AlpacaResp r = f.get("position", {{"clienttransactionid", "4000000000"}});
  CHECK_CONTAINS(r.body, "\"ClientTransactionID\":4000000000,\"ServerTransactionID\":1");
  r = f.get("position", {{"ClientTransactionID", "42"}});
  CHECK_CONTAINS(r.body, "\"ClientTransactionID\":42,\"ServerTransactionID\":2");
  r = f.get("position", {{"ClientTransactionID", "-5"}});
  CHECK_CONTAINS(r.body, "\"ClientTransactionID\":0,\"ServerTransactionID\":3");
  r = f.get("position", {{"ClientTransactionID", "99999999999"}});
  CHECK_CONTAINS(r.body, "\"ClientTransactionID\":0,\"ServerTransactionID\":4");
  r = f.get("position", {{"ClientTransactionID", "zz"}});
  CHECK_CONTAINS(r.body, "\"ClientTransactionID\":0,\"ServerTransactionID\":5");
  CHECK_EQ(f.tid, 5u);
}

TEST(case_insensitive_routing) {
  Fx f;
  CHECK_CONTAINS(f.call("get", "/API/V1/Focuser/0/POSITION").body, "\"Value\":100");
  CHECK_CONTAINS(f.call("Put", "/api/v1/focuser/0/Move", {{"pOsItIoN", "5"}}).body, "\"ErrorNumber\":0");
  CHECK_EQ(f.t.last_move, 5);
}

TEST(http_400_cases) {
  Fx f;
  AlpacaResp r = f.get("bogus");
  CHECK_EQ(r.http, 400);
  CHECK_STR(r.content_type, "text/plain");
  CHECK_EQ(f.tid, 0u);
  CHECK_EQ(f.call("GET", "/api/v1/focuser/1/position").http, 400);
  CHECK_EQ(f.call("GET", "/api/v1/camera/0/position").http, 400);
  CHECK_EQ(f.call("GET", "/nothing").http, 400);
  CHECK_EQ(f.call("GET", "/api/v1/focuser/0").http, 400);
  CHECK_EQ(f.call("PUT", "/api/v1/focuser/0/position").http, 400);   // GET-only member
  CHECK_EQ(f.call("GET", "/api/v1/focuser/0/move").http, 400);       // PUT-only member
  CHECK_EQ(f.call("GET", "/api/v1/focuser/0/halt").http, 400);
  CHECK_EQ(f.call("DELETE", "/api/v1/focuser/0/position").http, 400);
  CHECK_EQ(f.call("GET", "/management/v1/bogus").http, 400);
}

TEST(management) {
  Fx f;
  AlpacaResp r = f.call("GET", "/management/apiversions", {{"ClientTransactionID", "7"}});
  CHECK_STR(r.body, "{\"Value\":[1],\"ClientTransactionID\":7,\"ServerTransactionID\":1,\"ErrorNumber\":0,\"ErrorMessage\":\"\"}");
  r = f.call("GET", "/management/v1/description");
  CHECK_CONTAINS(r.body, "\"Value\":{\"ServerName\":\"ScopeFocuser\",\"Manufacturer\":\"the author N. (DIY)\","
                         "\"ManufacturerVersion\":\"9.9\",\"Location\":\"Virtuoso GTi 150P\"}");
  r = f.call("get", "/management/v1/configureddevices");
  CHECK_CONTAINS(r.body, "\"Value\":[{\"DeviceName\":\"ScopeFocuser\",\"DeviceType\":\"Focuser\","
                         "\"DeviceNumber\":0,\"UniqueID\":\"abc-123\"}]");
  CHECK_CONTAINS(r.body, "\"ServerTransactionID\":3");
  CHECK_EQ(f.call("PUT", "/management/apiversions").http, 400);
}

TEST(discovery) {
  CHECK(alpaca_is_discovery("alpacadiscovery1", 16));
  CHECK(alpaca_is_discovery("alpacadiscovery1extra", 21));
  CHECK(!alpaca_is_discovery("alpacadiscovery", 15));
  CHECK(!alpaca_is_discovery("alpacadiscovery2", 16));
  CHECK(!alpaca_is_discovery("ALPACADISCOVERY1", 16));
  CHECK(!alpaca_is_discovery("", 0));
  CHECK(!alpaca_is_discovery(nullptr, 0));
  CHECK_STR(alpaca_discovery_reply(80), "{\"AlpacaPort\":80}");
  CHECK_STR(alpaca_discovery_reply(11111), "{\"AlpacaPort\":11111}");
}

TEST(json_escaping) {
  Fx f;
  f.t.reason = "say \"hi\" \\ back\nline\ttab\x01";
  f.t.move_rc = 0x40B;
  AlpacaResp r = f.put("move", {{"Position", "1"}});
  CHECK_CONTAINS(r.body, "\"ErrorMessage\":\"say \\\"hi\\\" \\\\ back\\nline\\ttab\\u0001\"");
  f.info.device_name = "a\"b";
  CHECK_CONTAINS(f.get("name").body, "\"Value\":\"a\\\"b\"");
}

// ---- adapter ----

namespace {
struct FakeStepper : IStepper {
  int32_t pos = 0, tgt = 0;
  bool run = false;
  void enable(bool) override {}
  void moveTo(int32_t t) override { tgt = t; run = true; }
  bool running() override { return run; }
  void stop() override { run = false; }
  void forceStop() override { run = false; }
  int32_t position() override { return pos; }
  void setPosition(int32_t p) override { pos = p; }
  void setSlow(bool) override {}
};
}  // namespace

TEST(adapter_offset_math) {
  FakeStepper st;
  Focuser f(st);
  f.setLimits(-1516, 900);
  f.setOvershoot(0);
  f.begin(-1000);
  AlpacaFocuser a(f, -1516);
  const int K = cfg::ALPACA_USTEPS_PER_STEP;
  CHECK_EQ(K, 16);
  CHECK_EQ(a.position(), (516 + K / 2) / K);     // 32: nearest full step
  CHECK_EQ(a.maxStep(), (900 + 1516) / K);       // 151
  CHECK_EQ(a.maxIncrement(), a.maxStep());
  CHECK(std::abs(a.stepSizeUm() - units::um_per_ustep() * K) < 1e-9);
  CHECK(!a.isMoving());
  CHECK(!a.connected());
  a.setConnected(true);
  CHECK(a.connected());

  CHECK_EQ(a.move(100), 0);
  CHECK(a.isMoving());
  CHECK_EQ(st.tgt, 100 * K - 1516);  // final leg target in internal units
  CHECK_EQ(a.move(-1), 0x401);
  CHECK_EQ(a.move(a.maxStep() + 1), 0x401);

  // position clamps at 0 when the counter sits below the zero mark
  st.pos = -1600;
  CHECK_EQ(a.position(), 0);
  a.halt();
  CHECK_EQ(a.halt(), 0);
}

TEST(adapter_refused_and_reasons) {
  FakeStepper st;
  Focuser f(st);
  f.setLimits(0, 2400);
  f.begin(0);
  AlpacaFocuser a(f, 0);
  f.setInhibit(INH_BATTERY, true);
  CHECK_EQ(a.move(10), 0x40B);
  CHECK_STR(a.refusedReason(), "battery cut-off");
  f.setInhibit(INH_BATTERY, false);
  f.setInhibit(INH_NO_DRIVER, true);
  CHECK_CONTAINS(a.refusedReason(), "driver not responding (VM off?)");
  f.setInhibit(INH_DRIVER_FAULT, true);
  CHECK_CONTAINS(a.refusedReason(), "driver fault");
  f.setInhibit(INH_BOOT, true);
  CHECK_CONTAINS(a.refusedReason(), "re-zero prompt on the handheld not answered");
}

TEST(adapter_through_router) {
  FakeStepper st;
  Focuser f(st);
  f.setLimits(0, 800);
  f.setOvershoot(0);
  f.begin(0);
  AlpacaFocuser a(f, 0);
  AlpacaServerInfo info;
  uint32_t tid = 0;
  alpaca_handle("PUT", "/api/v1/focuser/0/connected", {{"Connected", "true"}}, a, info, tid);
  AlpacaResp r = alpaca_handle("PUT", "/api/v1/focuser/0/move", {{"Position", "30"}}, a, info, tid);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":0");
  CHECK_EQ(st.tgt, 30 * cfg::ALPACA_USTEPS_PER_STEP);
  f.setInhibit(INH_BATTERY, true);
  r = alpaca_handle("PUT", "/api/v1/focuser/0/move", {{"Position", "10"}}, a, info, tid);
  CHECK_CONTAINS(r.body, "\"ErrorNumber\":1035");
  CHECK_CONTAINS(r.body, "battery cut-off");
}

RUN_TESTS()
