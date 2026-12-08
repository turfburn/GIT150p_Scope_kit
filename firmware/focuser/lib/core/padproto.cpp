#include "padproto.h"
#include <cstdlib>
#include "config.h"

std::string PadTx::press(char dir, uint32_t now_ms) {
  if (dir != 'N' && dir != 'S' && dir != 'E' && dir != 'W') return "";
  held_ = dir;
  capped_ = false;
  last_hb_ = press_ms_ = now_ms;
  return std::string("move ") + dir;
}

std::string PadTx::release() {
  if (!held_) return "";
  held_ = 0;
  return "stop";
}

std::string PadTx::abortAll() {
  held_ = 0;
  return "abort";
}

std::string PadTx::rate(int delta) { return delta > 0 ? "rate+" : delta < 0 ? "rate-" : ""; }

std::string PadTx::autofocus(bool bahtinov) { return bahtinov ? "afb" : "af"; }

std::string PadTx::gotoTarget(int id) { return id < 0 ? "" : "goto " + std::to_string(id); }

std::string PadTx::tick(uint32_t now_ms) {
  if (held_ && now_ms - press_ms_ >= cfg::PAD_HOLD_MAX_MS) {  // backstop for a stuck press
    held_ = 0;
    capped_ = true;
    return "stop";
  }
  if (!held_ || now_ms - last_hb_ < cfg::PAD_HB_MS) return "";
  last_hb_ = now_ms;
  return "hb";
}

PadIn pad_parse_host(const std::string &line) {
  PadIn in;
  if (line.rfind("RATE ", 0) == 0) {
    in.kind = PadIn::Rate;
    in.rate = std::atoi(line.c_str() + 5);
  } else if (line == "MOUNT ok" || line == "MOUNT none") {
    in.kind = PadIn::Mount;
    in.mount_ok = line == "MOUNT ok";
  } else if (line.rfind("MSG ", 0) == 0) {
    in.kind = PadIn::Msg;
    in.text = line.substr(4);
  } else if (line.rfind("TGTEND", 0) == 0) {
    in.kind = PadIn::TargetsEnd;
    in.rate = line.size() > 7 ? std::atoi(line.c_str() + 7) : 0;
  } else if (line.rfind("TGT ", 0) == 0) {
    // TGT <id>|<name>|<type>|<mag>|<alt>; malformed lines are ignored (kind None).
    std::string f[5];
    size_t start = 4, k = 0;
    for (; k < 5; ++k) {
      size_t bar = line.find('|', start);
      f[k] = line.substr(start, bar == std::string::npos ? std::string::npos : bar - start);
      if (bar == std::string::npos) { ++k; break; }
      start = bar + 1;
    }
    if (k == 5 && !f[0].empty() && !f[1].empty()) {
      in.kind = PadIn::Target;
      in.target.id = std::atoi(f[0].c_str());
      in.target.name = f[1].substr(0, 40);
      in.target.type = f[2].substr(0, 16);
      in.target.mag = f[3].empty() ? 99.0f : (float)std::atof(f[3].c_str());
      in.target.alt = f[4].empty() ? -99 : std::atoi(f[4].c_str());
    }
  }
  return in;
}
