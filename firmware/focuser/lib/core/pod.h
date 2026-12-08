// Button pod logic (docs/design/button_pod.md). Pure C++, no Arduino: the HAL reads the MCP23017 and feeds
// snapshots in; this turns them into actions on a PodSink. Unit-tested on the laptop (test/test_pod.cpp).
//
// Inputs (all buttons normally open to GND, internal pull-ups, so a pressed key reads 0):
//   A0 N  A1 S  A2 W  A3 E  A4 Focus IN  A5 Focus OUT  A6 STOP  A7 LEDs dim (output)
//   B0 encoder A  B1 encoder B  B2 encoder push  B3 LEDs bright (output)  B4-B7 spare
// Bit i of a 16-bit word = GPA i (i < 8) or GPB i-8.
#pragma once
#include <cstdint>

namespace pod {
enum Bit : uint8_t { N = 0, S = 1, W = 2, E = 3, IN = 4, OUT = 5, STOP = 6, ENC_A = 8, ENC_B = 9, PUSH = 10 };
constexpr uint16_t pmask(uint8_t b) { return (uint16_t)(1u << b); }
constexpr uint16_t KEYS = pmask(N) | pmask(S) | pmask(W) | pmask(E) | pmask(IN) | pmask(OUT) | pmask(STOP) | pmask(PUSH);
constexpr uint16_t ENC = pmask(ENC_A) | pmask(ENC_B);
}  // namespace pod

// What the pod asks the app to do. Same meaning as the on-screen controls.
struct PodSink {
  virtual ~PodSink() = default;
  virtual void podSlew(char dir) = 0;       // N S E W: start a mount slew (like holding a pad arrow)
  virtual void podSlewStop() = 0;           // release
  virtual void podJog(int dir) = 0;         // one focus step of the selected size; +1 out, -1 in
  virtual void podHoldStart(int dir) = 0;   // hold-to-drive
  virtual void podHoldEnd() = 0;
  virtual void podStop() = 0;               // STOP key: focuser and mount
  virtual void podRate(int delta) = 0;      // knob in mount mode: slew rate +/-
  virtual void podStepSize(int delta) = 0;  // knob in focus mode: jog step size +/-
  virtual void podKnobLong() = 0;           // knob pushed and held POD_LONG_MS: open / close the knob menu
  virtual void podMenuTurn(int delta) = 0;  // menu open: a detent (move the highlight, or change the value)
  virtual void podMenuClick() = 0;          // menu open: a short push (select / deselect)
  virtual void podKnobFocus(int delta) = 0; // knob FOCUS mode: a detent = one knob focus step (+ out)
};

// One read of the MCP23017: GPIO now, plus the interrupt latch (INTF = pins that changed since the last read,
// INTCAP = the port at the first change), so an encoder edge between two polls isn't lost.
struct PodSample {
  uint16_t gpio = 0xFFFF;
  uint16_t intf = 0;
  uint16_t intcap = 0xFFFF;
};

class Pod {
 public:
  // Pod (re)detected. Keys already held are ignored until released (a key stuck at power-up does nothing).
  void reset();
  // Reads failed / pod unplugged: end any slew or hold in progress.
  void lost(PodSink &out);
  void update(const PodSample &s, uint32_t now_ms, PodSink &out);

  // The app says when its knob menu is open: detents and short pushes then go to podMenuTurn / podMenuClick.
  void setMenu(bool open) { menu_ = open; }
  // Knob FOCUS mode (a menu setting): detents drive the focuser; a short push does nothing (no mode switch).
  void setKnobDrive(bool on) { drive_ = on; }
  bool knobDrive() const { return drive_; }
  bool knobFocus() const { return knob_focus_; }  // knob sets the focus step (true) or the mount rate (false)
  uint32_t activity() const { return activity_; }  // bumps on every debounced key edge and knob detent
  bool stuck() const { return stuck_ != 0; }      // a key passed the maximum press time and was cut off
  uint16_t pressed() const { return deb_; }       // debounced, 1 = pressed (KEYS bits only)
  int32_t encoderCount() const { return enc_total_; }  // detents since reset (bench readout)

 private:
  void keyEdge(uint8_t b, bool down, uint32_t now, PodSink &out);
  void encFeed(uint8_t ab, PodSink &out);
  void encDetent(int d, PodSink &out);
  void stopAll(PodSink &out);

  bool fresh_ = true;
  uint16_t raw_ = 0, deb_ = 0, ignore_ = 0, stuck_ = 0;
  uint32_t change_ms_[16] = {};
  uint32_t down_ms_[16] = {};
  // slew: one direction at a time
  int8_t slew_key_ = -1;     // key waiting out the hold time, or slewing
  bool slewing_ = false;
  // focus: one key at a time
  int8_t focus_key_ = -1;
  bool holding_ = false;
  bool knob_focus_ = false;
  bool menu_ = false;
  bool drive_ = false;
  bool push_long_ = false;   // this push already fired podKnobLong: its release does nothing
  uint32_t activity_ = 0;
  // encoder
  uint8_t enc_prev_ = 3;
  int enc_acc_ = 0;
  int32_t enc_total_ = 0;
};
