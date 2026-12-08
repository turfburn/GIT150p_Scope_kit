#include "moonlite.h"
#include <cstdio>

namespace {

constexpr size_t MAX_FRAME = 16;  // longest real command is ":SNxxxx#" / ":SPxxxx#"

std::string hex4(int32_t v) {
  if (v < 0) v = 0;
  if (v > 0xFFFF) v = 0xFFFF;
  char b[8];
  std::snprintf(b, sizeof b, "%04X#", (unsigned)v);
  return b;
}

// 1..4 hex digits -> value; false on anything else.
bool parse_hex(const std::string &s, int32_t &v) {
  if (s.empty() || s.size() > 4) return false;
  v = 0;
  for (char c : s) {
    int d = (c >= '0' && c <= '9') ? c - '0' : (c >= 'A' && c <= 'F') ? c - 'A' + 10
          : (c >= 'a' && c <= 'f') ? c - 'a' + 10 : -1;
    if (d < 0) return false;
    v = v * 16 + d;
  }
  return true;
}

}  // namespace

bool MoonliteLink::feed(char c, std::string &out) {
  if (!in_frame_) {
    if (c != ':') return false;
    in_frame_ = true;
    buf_.clear();
    return true;
  }
  if (c == ':') { buf_.clear(); return true; }  // a new frame restarts a broken one
  if (c == '#') {
    in_frame_ = false;
    handle(buf_, out);
    buf_.clear();
    return true;
  }
  if (c == '\r' || c == '\n') return true;  // stray line ends inside a frame: ignore
  if (buf_.size() >= MAX_FRAME) { in_frame_ = false; buf_.clear(); return true; }  // garbage: drop the frame
  buf_ += c;
  return true;
}

void MoonliteLink::handle(const std::string &cmd, std::string &out) {
  ++frames_;
  if (cmd.size() < 1) return;
  const std::string op = cmd.substr(0, 2), arg = cmd.size() > 2 ? cmd.substr(2) : "";

  if (op == "GP") { out += hex4(dev_.position()); return; }
  if (op == "GN") { out += hex4(target_ >= 0 ? target_ : dev_.position()); return; }
  if (op == "GI") { out += dev_.isMoving() ? "01#" : "00#"; return; }
  if (op == "SN") {
    int32_t v;
    if (!parse_hex(arg, v)) return;
    const int32_t m = dev_.maxStep();
    target_ = v > m ? m : v;
    return;
  }
  if (op == "FG") {
    if (target_ < 0) return;
    if (dev_.move(target_) != 0) ++moves_refused_;  // Moonlite has no error reply: the position just doesn't change
    return;
  }
  if (op == "FQ") { dev_.halt(); return; }
  if (op == "SP") { ++syncs_ignored_; return; }  // sync refused (the author 11-30): zero belongs to auto-zero / RE-ZERO
  if (op == "GT") {
    // Signed 16-bit, half degrees C. Board sensor (die temperature), see AppStatus::temp_c.
    int32_t h = std::isnan(temp_c_) ? 0 : (int32_t)std::lround(temp_c_ * 2.0f);
    out += hex4(h & 0xFFFF);
    return;
  }
  if (op == "GV") { out += "10#"; return; }
  if (op == "GH") { out += "00#"; return; }   // always full step
  if (op == "GD") { out += "02#"; return; }   // step delay: speed is the box's own
  if (op == "GC") { out += "00#"; return; }   // temperature coefficient: no compensation
  if (op == "GB") { out += "00#"; return; }
  // :SF# :SH# :SDxx# :SCxx# :+# :-# :POxx# :C# :PH# and anything unknown: accepted quietly, no reply.
}
