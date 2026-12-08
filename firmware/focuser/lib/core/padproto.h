// Pad link line protocol (doc 10 "Mode A", carried over TCP instead of USB serial).
// Box -> host: "hello focuser <ver>", "move N|S|E|W", "stop", "abort", "rate+", "rate-", "hb",
//               "af" (SharpCap AF), "afb" (Bahtinov), "targets" (send list), "goto <id>"
// Host -> box: "RATE n", "MOUNT ok|none", "MSG <text>", "TGT <id>|<name>|<type>|<mag>|<alt>", "TGTEND <n>"
// STANDIN(D4): port and exact strings are ours; the host client (host/padlink_client.py) mirrors them.
#pragma once
#include <cstdint>
#include <string>

// Box side: turns UI events into lines, and emits "hb" every PAD_HB_MS while a direction is held.
class PadTx {
 public:
  // Each returns the line to send (no newline); "" = nothing to send.
  std::string press(char dir, uint32_t now_ms);  // dir in N S E W
  std::string release();                         // -> "stop" if a direction was held
  std::string abortAll();                        // STOP key -> "abort"
  std::string rate(int delta);                   // -> "rate+" / "rate-"
  std::string autofocus(bool bahtinov);          // "af" / "afb"; UNCERTAIN(D19): SharpCap side unverified
  std::string requestTargets() { return "targets"; }
  std::string gotoTarget(int id);                // "goto <id>"
  // -> "hb" when due while held; -> "stop" once the hold passes PAD_HOLD_MAX_MS (capped() is then true until the
  // next press, and the later release sends nothing).
  std::string tick(uint32_t now_ms);
  bool held() const { return held_ != 0; }
  bool capped() const { return capped_; }
  void linkLost() { held_ = 0; }
 private:
  char held_ = 0;
  bool capped_ = false;
  uint32_t last_hb_ = 0, press_ms_ = 0;
};

struct PadTarget {
  int id = -1;
  std::string name, type;
  float mag = 99.0f;   // 99 = unknown
  int alt = -99;       // degrees above the horizon now (host computes; the box has no clock), -99 = unknown
};

struct PadIn {
  enum Kind { None, Rate, Mount, Msg, Target, TargetsEnd } kind = None;
  int rate = 0;        // RATE n, or the count for TGTEND
  bool mount_ok = false;
  std::string text;
  PadTarget target;
};
// Parses one host line (no newline). Unknown lines -> kind None.
PadIn pad_parse_host(const std::string &line);
