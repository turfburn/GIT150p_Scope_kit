// App: the one object the UI talks to. Owns the focuser, battery, settings, pad link state.
// All calls from the main loop (LVGL callbacks run inside ui_tick(), on the same thread).
#pragma once
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>
#include "battery.h"
#include "focuser.h"
#include "loaddet.h"
#include "padproto.h"
#include "settings.h"

enum class Preset : uint8_t { Camera, Visual, LastGood };

struct AppStatus {
  int32_t pos_us = 0;          // internal µsteps
  double pos_mm = 0;           // CAD scale (0 = drawtube in, bottom stop -0.5)
  bool moving = false;
  bool unsettled = false;      // last motion ended outward: offer SETTLE INWARD
  bool settling = false;       // on the inward finish leg of a move
  bool autozero = false;       // auto-zero (seek + confirms) running
  uint8_t inhibits = 0;        // Inhibit bits (focuser.h)
  const char *fault = "";      // driver fault text, "" if none
  bool driver_ok = false;
  BattState batt = BattState::Absent;
  float batt_v = 0;
  int batt_pct = -1;           // -1 = no reading
  bool boot_prompt = true;     // re-zero / keep question pending
  int wifi_clients = 0;
  bool alpaca_connected = false;
  bool pad_link = false;       // Settings::pad_link: Wi-Fi pad link features on (else hidden; laptop-only setup)
  bool pad_host = false;       // CenterBox pad client connected
  bool mount_ok = false;       // from the host's "MOUNT ok"
  int pad_rate = 0;            // from the host's "RATE n" (0 = unknown)
  char host_msg[81] = "";      // from the host's "MSG ..."
  char last_refusal[48] = "";  // why the last UI move was refused ("" = none)
  char ip[16] = "";
  float temp_c = NAN;          // STANDIN(D9): ESP32-S3 die sensor, reads above ambient (the author 11-30: close enough)
  bool usb_moonlite = false;   // USB port is speaking Moonlite (logs off on USB)
  bool usb_host = false;       // a Moonlite frame arrived within cfg::MOONLITE_LINK_MS
  bool approach = false;       // moving slowly in an end zone
  bool stall = false;          // StallGuard stop fired: position may be lost, re-zero
  bool pos_suspect = false;     // last move didn't end normally (fault, VM loss, power loss): re-zero, no KEEP
  bool remote_lock = false;     // SharpCap (Alpaca) moved the focuser recently: box focus moves refused
  uint16_t sg = 0xFFFF;        // last StallGuard reading while moving (bench diagnostics)
  bool targets_loading = false; // list requested, TGTEND not yet received
  uint32_t targets_gen = 0;    // increments each time a complete list arrives (UI rebuilds its list)
  bool pod = false;            // button pod connected
  bool pod_knob_focus = false; // pod knob sets the focus step (else the mount rate)
  bool pod_stuck = false;      // a pod key was held past the limit and cut off
  uint32_t pod_gen = 0;        // +1 on every knob turn / push (UI shows what the knob now sets)
  uint32_t pod_act = 0;        // +1 on every pod key edge / knob detent (UI shows the hand-control screen)
  uint16_t pod_keys = 0;       // debounced pod keys held now (pod::Bit masks)
  char pod_slew = 0;           // N S W E while a pod slew key is driving the mount, else 0
};

class App {
 public:
  void begin();
  void loop();                  // call every loop()
  const AppStatus &status() const { return st_; }
  Settings &settings() { return s_; }
  void saveSettings();          // persist + apply (current, overshoot, geometry, approach, backlight, calibration)

  // Focus
  void jogTap(int dir, Source src = Source::UI);    // one step of the selected size; dir +1 out, -1 in
  void holdStart(int dir, Source src = Source::UI); // hold-to-drive (OUT settles on release)
  void holdEnd();
  void stop();                  // STOP key: halt focuser and any pad slew
  void setJogIndex(int i);
  double jogStepUm() const;
  void gotoPreset(Preset p, Source src = Source::UI);
  void storePreset(Preset p);   // store the current position
  bool presetSet(Preset p) const;
  double presetMm(Preset p) const;
  void settle();                // SETTLE INWARD
  void moveToMm(double mm);     // STUB(D10): absolute entry UI not built; callable for tests/serial

  // Boot / re-zero
  void bootKeep();              // keep the saved position
  void bootRezero();            // knob is at the bottom stop: position = REZERO_AT
  void rezeroHere();            // same, from Setup (idle only)
  bool autoZero();              // seek the bottom stop + confirms (also answers the boot prompt); false = refused

  // Pad (alt-az mode sends to the host; focus mode is handled by the UI with jog/hold)
  void padPress(char dir);
  void padRelease();
  void padRate(int delta);
  void requestAutofocus(bool bahtinov);  // "af" / "afb" to the host (U19, D19, D20)

  // Targets (list lives on the laptop: the box has no clock to work out what's up; D21, D22)
  void requestTargets();                  // asks the host; the list fills in over the next second
  const std::vector<PadTarget> &targets() const { return targets_; }  // highest altitude first (host order)
  void gotoTarget(int id);                // host slews + plate-solve recentres (CenterBox goto)

  // Bench / test: line commands on the USB serial port (tools/autozero_test.py drives "az")
  void serialCommand(const std::string &line);

  // Setup
  void setBacklight(uint8_t pct);
  void setPodLed(uint8_t level);  // 0 off, 1 dim, 2 bright
  void setTouchLock(bool on);
  void setUsbMode(uint8_t mode);  // USB_LOGS / USB_MOONLITE (saved; applies now)
  void setPadLink(bool on);       // Wi-Fi pad link on/off (saved; applies now)
  // Pod knob menu (UI): events in arrival order. 'L' long push (open / close), 'C' click, '+' / '-' detent; 0 = none.
  char podMenuPop();
  void setPodMenu(bool open);   // UI says whether its knob menu is open (routes the knob)
  void setKnobDrive(bool on);   // knob FOCUS mode on/off (saved)
  void setKnobUm(int delta);    // knob focus step: next / previous of cfg::KNOB_FOCUS_UM_CHOICES (saved)

 private:
  void refuse(MoveResult r);
  void applyGeometry();         // scale, limits, zero, approach zone from settings
  void padSend(const std::string &line);
  Settings s_{};
  AppStatus st_{};
  Battery batt_;
  uint32_t last_batt_ms_ = 0, last_fault_ms_ = 0;
  uint32_t cutoff_ms_ = 0, batt_absent_ms_ = 0, remote_ms_ = 0;
  bool was_moving_ = false;
  uint32_t pad_gen_ = 0;
  // Auto-zero TEST loop (serial "az"): repeated slow probes into the bottom stop, logging where the load
  // detector trips. Measures repeatability; it does not change the zero.
  enum class Az : uint8_t { Off, ToStart, Settle, Probe, SeekStop, Final };
  struct AzRun {
    Az st = Az::Off;
    int cycles = 0, cycle = 0, no_trip = 0;
    double rps = 0;
    uint16_t ma = 0;
    float frac = 0;
    int32_t start_us = 0, limit_us = 0;
    uint32_t t_ms = 0, last_sample = 0;
    bool abort = false;
    bool seek = false;          // cycle 0: run to the stall, then zero there
    bool seek_ok = false;
    int32_t seek_counted = 0;   // counter at the seek trip, before re-zeroing
    std::vector<int32_t> trips;
  } az_;
  LoadDetector az_det_, jam_det_;
  bool jam_on_ = false;
  std::string ser_buf_;
  uint32_t ml_last_ms_ = 0, ml_frames_seen_ = 0, ml_syncs_seen_ = 0, temp_ms_ = 0;
  void pollSerial();
  void useUsbFor(bool moonlite);  // runtime switch (not saved): logs on/off on USB
  void azTick(uint32_t now);
  bool azStart(int cycles, double rps, uint16_t ma, float frac);
  void azFinish(const char *why);
  uint8_t stall_hits_ = 0;
  // Button pod (docs/design/button_pod.md)
  void podTick(uint32_t now);
  uint8_t pod_addr_ = 0, pod_fails_ = 0;
  uint32_t pod_poll_ms_ = 0, pod_probe_ms_ = 0;
  friend struct PodActions;
  char pod_menu_q_[8] = {};
  int knob_pending_ = 0;        // knob FOCUS-mode clicks not yet sent as a move
  uint32_t knob_ms_ = 0;         // last such click
  uint8_t pod_menu_n_ = 0;
  void podMenuPush(char e) { if (pod_menu_n_ < sizeof pod_menu_q_) pod_menu_q_[pod_menu_n_++] = e; }
  std::vector<PadTarget> targets_, incoming_;
};

extern App app;
