// ASCOM Alpaca focuser router. Pure C++17, no Arduino. See alpaca.h for the contract.
#include "alpaca.h"
#include "units.h"

#include <cstdio>
#include <cstring>

#include "config.h"
#include "focuser.h"

namespace {

constexpr int ERR_NOT_IMPL = 0x400;
constexpr int ERR_INVALID_VALUE = 0x401;
constexpr int ERR_NOT_CONNECTED = 0x407;
constexpr int ERR_INVALID_OP = 0x40B;

std::string lower(const std::string &s) {
  std::string r = s;
  for (auto &c : r)
    if (c >= 'A' && c <= 'Z') c = (char)(c - 'A' + 'a');
  return r;
}

std::string json_escape(const std::string &s) {
  std::string r = "\"";
  for (unsigned char c : s) {
    switch (c) {
      case '"': r += "\\\""; break;
      case '\\': r += "\\\\"; break;
      case '\n': r += "\\n"; break;
      case '\r': r += "\\r"; break;
      case '\t': r += "\\t"; break;
      case '\b': r += "\\b"; break;
      case '\f': r += "\\f"; break;
      default:
        if (c < 0x20) {
          char buf[8];
          std::snprintf(buf, sizeof buf, "\\u%04x", c);
          r += buf;
        } else {
          r += (char)c;
        }
    }
  }
  r += '"';
  return r;
}

const std::string *find_param(const Params &p, const char *name_lc) {
  for (const auto &kv : p)
    if (lower(kv.first) == name_lc) return &kv.second;
  return nullptr;
}

// Plain decimal integer with optional sign; whole string, within int32.
bool parse_i32(const std::string &s, int32_t &out) {
  size_t i = 0;
  bool neg = false;
  if (i < s.size() && (s[i] == '-' || s[i] == '+')) neg = s[i++] == '-';
  if (i >= s.size()) return false;
  int64_t v = 0;
  for (; i < s.size(); ++i) {
    if (s[i] < '0' || s[i] > '9') return false;
    v = v * 10 + (s[i] - '0');
    if (v > 2147483648LL) return false;
  }
  if (neg) v = -v;
  if (v > INT32_MAX || v < INT32_MIN) return false;
  out = (int32_t)v;
  return true;
}

uint32_t parse_client_tid(const Params &p) {
  const std::string *s = find_param(p, "clienttransactionid");
  if (!s || s->empty()) return 0;
  uint64_t v = 0;
  for (char c : *s) {
    if (c < '0' || c > '9') return 0;
    v = v * 10 + (uint64_t)(c - '0');
    if (v > 0xFFFFFFFFull) return 0;
  }
  return (uint32_t)v;
}

bool parse_bool(const std::string &s, bool &out) {
  std::string l = lower(s);
  if (l == "true") { out = true; return true; }
  if (l == "false") { out = false; return true; }
  return false;
}

std::string num(int64_t v) { return std::to_string(v); }

struct Ctx {
  uint32_t client_tid, server_tid;
};

// value_json == nullptr: omit Value (method-only call or error).
AlpacaResp reply(const Ctx &c, int err, const std::string &msg, const std::string *value_json) {
  AlpacaResp r;
  r.http = 200;
  std::string b = "{";
  if (value_json && err == 0) b += "\"Value\":" + *value_json + ",";
  b += "\"ClientTransactionID\":" + num(c.client_tid);
  b += ",\"ServerTransactionID\":" + num(c.server_tid);
  b += ",\"ErrorNumber\":" + num(err);
  b += ",\"ErrorMessage\":" + json_escape(msg) + "}";
  r.body = b;
  return r;
}

AlpacaResp ok(const Ctx &c, const std::string &value_json) { return reply(c, 0, "", &value_json); }
AlpacaResp ok_void(const Ctx &c) { return reply(c, 0, "", nullptr); }
AlpacaResp err(const Ctx &c, int n, const std::string &msg) { return reply(c, n, msg, nullptr); }

AlpacaResp bad_request(const std::string &why) {
  AlpacaResp r;
  r.http = 400;
  r.content_type = "text/plain";
  r.body = why;
  return r;
}

std::string bool_json(bool b) { return b ? "true" : "false"; }

std::string fmt_double(double d) {
  char buf[48];
  std::snprintf(buf, sizeof buf, "%.6f", d);
  return buf;
}

std::vector<std::string> split_path(const std::string &path) {
  std::vector<std::string> parts;
  std::string cur;
  for (char c : path) {
    if (c == '/') {
      if (!cur.empty()) parts.push_back(cur);
      cur.clear();
    } else {
      cur += c;
    }
  }
  if (!cur.empty()) parts.push_back(cur);
  return parts;
}

AlpacaResp handle_management(const std::string &method, const std::string &name, const Ctx &c,
                             const AlpacaServerInfo &info) {
  if (method != "get") return bad_request("management API is GET only");
  if (name == "apiversions") return ok(c, "[1]");
  if (name == "description") {
    std::string v = "{\"ServerName\":" + json_escape(info.server_name) +
                    ",\"Manufacturer\":" + json_escape(info.manufacturer) +
                    ",\"ManufacturerVersion\":" + json_escape(info.version) +
                    ",\"Location\":" + json_escape(info.location) + "}";
    return ok(c, v);
  }
  if (name == "configureddevices") {
    std::string v = "[{\"DeviceName\":" + json_escape(info.device_name) +
                    ",\"DeviceType\":\"Focuser\",\"DeviceNumber\":0,\"UniqueID\":" +
                    json_escape(info.unique_id) + "}]";
    return ok(c, v);
  }
  return bad_request("unknown management endpoint");
}

enum class M { Get, Put, Both };

struct Member {
  const char *name;
  M methods;
};

const Member kMembers[] = {
    {"absolute", M::Get},      {"ismoving", M::Get},       {"maxincrement", M::Get},
    {"maxstep", M::Get},       {"position", M::Get},       {"stepsize", M::Get},
    {"tempcomp", M::Both},     {"tempcompavailable", M::Get}, {"temperature", M::Get},
    {"halt", M::Put},          {"move", M::Put},           {"connected", M::Both},
    {"description", M::Get},   {"driverinfo", M::Get},     {"driverversion", M::Get},
    {"interfaceversion", M::Get}, {"name", M::Get},        {"supportedactions", M::Get},
    {"action", M::Put},        {"commandblind", M::Put},   {"commandbool", M::Put},
    {"commandstring", M::Put},
};

}  // namespace

AlpacaResp alpaca_handle(const std::string &method_in, const std::string &path, const Params &params,
                         AlpacaTarget &dev, const AlpacaServerInfo &info, uint32_t &server_tid) {
  const std::string method = lower(method_in);
  if (method != "get" && method != "put") return bad_request("unsupported HTTP method");

  const std::vector<std::string> parts = split_path(lower(path));
  const bool is_get = method == "get";

  // Route first so unknown paths do not consume a transaction id.
  bool mgmt = false;
  std::string member;
  if (parts.size() == 2 && parts[0] == "management" && parts[1] == "apiversions") {
    mgmt = true;
    member = parts[1];
  } else if (parts.size() == 3 && parts[0] == "management" && parts[1] == "v1") {
    mgmt = true;
    member = parts[2];
  } else if (parts.size() == 5 && parts[0] == "api" && parts[1] == "v1" && parts[2] == "focuser") {
    if (parts[3] != "0") return bad_request("unknown device number");
    member = parts[4];
  } else {
    return bad_request("unknown path");
  }

  Ctx c{parse_client_tid(params), 0};

  if (mgmt) {
    if (member != "apiversions" && member != "description" && member != "configureddevices")
      return bad_request("unknown management endpoint");
    c.server_tid = ++server_tid;
    return handle_management(method, member, c, info);
  }

  const Member *m = nullptr;
  for (const auto &k : kMembers)
    if (member == k.name) { m = &k; break; }
  if (!m) return bad_request("unknown member");
  if ((is_get && m->methods == M::Put) || (!is_get && m->methods == M::Get))
    return bad_request("wrong HTTP method for this member");

  c.server_tid = ++server_tid;

  // ---- connected ----
  if (member == "connected") {
    if (is_get) return ok(c, bool_json(dev.connected()));
    const std::string *p = find_param(params, "connected");
    bool b;
    if (!p || !parse_bool(*p, b)) return err(c, ERR_INVALID_VALUE, "Connected must be true or false");
    dev.setConnected(b);
    return ok_void(c);
  }

  // ---- common, static ----
  if (member == "description") return ok(c, json_escape("ScopeFocuser motorized focuser (" + info.device_name + ")"));
  if (member == "driverinfo") return ok(c, json_escape("ScopeFocuser Alpaca focuser, firmware " + info.version));
  if (member == "driverversion") return ok(c, json_escape(info.version));
  if (member == "interfaceversion") return ok(c, "3");
  if (member == "name") return ok(c, json_escape(info.device_name));
  if (member == "supportedactions") return ok(c, "[]");
  if (member == "action" || member == "commandblind" || member == "commandbool" || member == "commandstring")
    return err(c, ERR_NOT_IMPL, "Not implemented");

  // ---- focuser ----
  if (member == "absolute") return ok(c, "true");
  if (member == "tempcompavailable") return ok(c, "false");
  if (member == "temperature") return err(c, ERR_NOT_IMPL, "Temperature is not implemented");
  if (member == "tempcomp") {
    if (is_get) return ok(c, "false");
    const std::string *p = find_param(params, "tempcomp");
    bool b;
    if (!p || !parse_bool(*p, b)) return err(c, ERR_INVALID_VALUE, "TempComp must be true or false");
    if (b) return err(c, ERR_NOT_IMPL, "Temperature compensation is not available");
    return ok_void(c);
  }
  if (member == "ismoving") return ok(c, bool_json(dev.isMoving()));
  if (member == "maxincrement") return ok(c, num(dev.maxIncrement()));
  if (member == "maxstep") return ok(c, num(dev.maxStep()));
  if (member == "position") return ok(c, num(dev.position()));
  if (member == "stepsize") return ok(c, fmt_double(dev.stepSizeUm()));

  if (member == "halt") {
    if (!dev.connected()) return err(c, ERR_NOT_CONNECTED, "Not connected");
    int e = dev.halt();
    if (e) return err(c, e, dev.refusedReason());
    return ok_void(c);
  }
  if (member == "move") {
    if (!dev.connected()) return err(c, ERR_NOT_CONNECTED, "Not connected");
    const std::string *p = find_param(params, "position");
    int32_t pos;
    if (!p || !parse_i32(*p, pos)) return err(c, ERR_INVALID_VALUE, "Position must be an integer");
    if (pos < 0 || pos > dev.maxStep()) return err(c, ERR_INVALID_VALUE, "Position out of range");
    int e = dev.move(pos);
    if (e == ERR_INVALID_VALUE) return err(c, e, "Position out of range");
    if (e) return err(c, e, dev.refusedReason());
    return ok_void(c);
  }

  return bad_request("unknown member");
}

bool alpaca_is_discovery(const char *buf, size_t n) {
  static const char kMagic[] = "alpacadiscovery1";
  return buf && n >= 16 && std::memcmp(buf, kMagic, 16) == 0;
}

std::string alpaca_discovery_reply(uint16_t http_port) {
  return "{\"AlpacaPort\":" + std::to_string(http_port) + "}";
}

// ---- AlpacaFocuser adapter ----

bool AlpacaFocuser::isMoving() { return f_.isMoving(); }

static constexpr int32_t K = cfg::ALPACA_USTEPS_PER_STEP;

int32_t AlpacaFocuser::position() {
  int32_t p = f_.position() - zero_;
  return p < 0 ? 0 : (p + K / 2) / K;  // nearest full step
}

int32_t AlpacaFocuser::maxStep() {
  int32_t m = f_.softMax() - zero_;
  return m < 0 ? 0 : m / K;
}

double AlpacaFocuser::stepSizeUm() { return units::um_per_ustep() * K; }

int AlpacaFocuser::move(int32_t position) {
  if (position < 0 || position > maxStep()) return ERR_INVALID_VALUE;
  return f_.moveTo(zero_ + position * K, Source::Alpaca) == MoveResult::Refused ? ERR_INVALID_OP : 0;
}

int AlpacaFocuser::halt() {
  f_.halt();
  return 0;
}

std::string AlpacaFocuser::refusedReason() {
  uint8_t h = f_.inhibits();
  std::string r;
  auto add = [&r](const char *s) {
    if (!r.empty()) r += "; ";
    r += s;
  };
  if (h & INH_BATTERY) add("battery cut-off");
  if (h & INH_NO_DRIVER) add("driver not responding (VM off?)");
  if (h & INH_DRIVER_FAULT) add("driver fault");
  if (h & INH_BOOT) add("re-zero prompt on the handheld not answered");
  if (h & INH_BATT_SENSE) add("no battery reading on the handheld (sense wire?)");
  if (r.empty()) r = "move refused";
  return r;
}
