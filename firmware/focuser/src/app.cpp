#include "app.h"
#include <Arduino.h>
#include <WiFi.h>
#include "alpaca.h"
#include "config.h"
#include "diag.h"
#include "hal_board.h"
#include "hal_pod.h"
#include "hal_stepper.h"
#include "hal_store.h"
#include "moonlite.h"
#include "net.h"
#include "padproto.h"
#include "pod.h"
#include "units.h"
#include <algorithm>
#include <cmath>

App app;

static HalStepper hal;
static Focuser focuser(hal);
static int32_t zeroUs() { return units::mm_to_usteps(app.settings().stop_bottom_mm); }  // Alpaca 0 = bottom stop (C3)
static AlpacaFocuser alpacaDev(focuser, 0);
static MoonliteLink moonlite(alpacaDev);  // same step units and safety path as Alpaca (moves use Source::Alpaca)
static PadTx padtx;
static Pod pod_logic;

// Pod keys do what the same on-screen control does. Focus moves use Source::Pod (touch lock doesn't apply).
struct PodActions : PodSink {
  App &a;
  explicit PodActions(App &app) : a(app) {}
  void podSlew(char d) override {
    if (!a.st_.pad_link) {  // laptop-only setup: slew keys do nothing (SharpCap / SynScan drive the mount)
      strlcpy(a.st_.last_refusal, "Pad link off: no slews", sizeof a.st_.last_refusal);
      return;
    }
    if (!a.st_.pad_host) strlcpy(a.st_.last_refusal, "No laptop link for slews", sizeof a.st_.last_refusal);
    a.padPress(d);
    a.st_.pod_slew = d;
  }
  void podSlewStop() override { a.padRelease(); a.st_.pod_slew = 0; }
  void podJog(int d) override { a.jogTap(d, Source::Pod); }
  void podHoldStart(int d) override { a.holdStart(d, Source::Pod); }
  void podHoldEnd() override { a.holdEnd(); }
  void podStop() override { a.stop(); a.st_.pod_slew = 0; }
  void podRate(int d) override { a.padRate(d); ++a.st_.pod_gen; }
  void podStepSize(int d) override { a.setJogIndex((int)a.s_.jog_index + d); ++a.st_.pod_gen; }
  void podKnobLong() override { a.podMenuPush('L'); }
  void podMenuTurn(int d) override { a.podMenuPush(d > 0 ? '+' : '-'); }
  void podMenuClick() override { a.podMenuPush('C'); }
  void podKnobFocus(int d) override { a.knob_pending_ += d; a.knob_ms_ = millis(); }
};

static int32_t &presetRef(Settings &s, Preset p) {
  return p == Preset::Camera ? s.preset_cam : p == Preset::Visual ? s.preset_vis : s.last_good;
}

void App::begin() {
  store::begin();
  s_ = store::loadSettings();
  useUsbFor(s_.usb_mode == USB_MOONLITE);  // before the first log line, so no log text waits for a Moonlite driver
  hal.begin(s_.run_ma);  // EN high first thing inside
  int32_t pos = 0;
  bool trusted = true;
  bool had = store::loadPosition(pos, trusted);
  st_.pos_suspect = had && !trusted;  // last session stopped mid-move: re-zero only
  applyGeometry();
  focuser.begin(pos);
  focuser.setInhibit(INH_BOOT, true);  // until the re-zero prompt is answered (D8)
  focuser.setInhibit(INH_NO_DRIVER, !hal.linkOk());
  focuser.setInhibit(INH_TOUCH_LOCK, s_.touch_lock);
  batt_.setCalibration(s_.batt_gain, s_.batt_offset_v);
  st_.boot_prompt = true;
  logf("[app] fw %s, position %s %.3f mm%s, driver %s\n", cfg::FW_VERSION, had ? "saved" : "default",
       units::usteps_to_mm(pos), st_.pos_suspect ? " (SUSPECT: a move was cut short)" : "",
       hal.linkOk() ? "ok" : "NOT RESPONDING");

  AlpacaServerInfo info;
  info.version = cfg::FW_VERSION;
  uint8_t mac[6];
  WiFi.macAddress(mac);
  char uid[40];
  snprintf(uid, sizeof uid, "scopefocuser-%02x%02x%02x%02x%02x%02x", mac[0], mac[1], mac[2], mac[3], mac[4], mac[5]);
  info.unique_id = uid;
  podhw::begin();
  st_.pad_link = s_.pad_link != 0;
  net::setPadEnabled(st_.pad_link);
  net::begin(s_, alpacaDev, info);
  strlcpy(st_.ip, net::ip(), sizeof st_.ip);
}

void App::loop() {
  uint32_t now = millis();
  net::poll();
  pollSerial();

  // Driver: retry the link while it's missing (VM may come on later); poll faults while moving.
  if (now - last_fault_ms_ >= 100 && (focuser.isMoving() || !hal.linkOk() || now - last_fault_ms_ >= 2000)) {
    last_fault_ms_ = now;
    if (!hal.linkOk()) {
      static uint32_t last_retry = 0;
      if (now - last_retry > 3000) {
        last_retry = now;
        bool ok = hal.checkLink();
        if (ok && (focuser.inhibits() & INH_NO_DRIVER)) diag::event(diag::EV_VM_BACK);
        focuser.setInhibit(INH_NO_DRIVER, !ok);
      }
    } else {
      bool f = hal.pollFault(focuser.isMoving()) != 0;
      if (!hal.linkOk()) {
        diag::event(diag::EV_VM_LOST, focuser.isMoving());
        focuser.setInhibit(INH_NO_DRIVER, true);  // VM went away: stop, then the retry above takes over
      } else {
        focuser.setInhibit(INH_DRIVER_FAULT, f);
        if (f) { logf("[tmc] FAULT %s\n", hal.faultText()); diag::event(diag::EV_TMC_FAULT); }
        if (focuser.isMoving() && !focuser.isProbing()) {  // the probe samples SG itself, faster
          // End detection: none is trusted yet. Log StallGuard so the bench shows whether a stop is visible.
          st_.sg = hal.sgResult();
          logf("[sg] %ld us %s sg=%u\n", (long)focuser.position(), focuser.inApproach() ? "slow" : "fast", st_.sg);
          // Jam limit (upper safety limit on drag): cruise only, coarse, never the probe's sensitive setting.
          if (hal.cruising() && !focuser.inApproach()) {
            if (!jam_on_) {
              jam_det_.setConfig({cfg::JAM_WARMUP_MS, cfg::JAM_BASELINE_N, cfg::JAM_FRAC, cfg::JAM_CONSEC});
              jam_det_.reset(now);
              jam_on_ = true;
            }
            if (jam_det_.sample(st_.sg, now)) {
              focuser.abortMove();
              st_.stall = true;
              jam_on_ = false;
              diag::event(diag::EV_JAM, st_.sg);
              logf("[jam] load at cruise: sg %u < %.0f%% of baseline %.0f, stopped at %ld us (re-zero)\n", st_.sg,
                   cfg::JAM_FRAC * 100.0, jam_det_.baseline(), (long)focuser.position());
            }
          } else {
            jam_on_ = false;
          }
          // STUB(D18): stall stop, off until stall_sg is set from bench data. SG4 trips at SG_RESULT <= 2*SGTHRS.
          if (s_.stall_sg && st_.sg != 0xFFFF && st_.sg <= 2u * s_.stall_sg) {
            if (++stall_hits_ >= 2) {
              focuser.halt();
              st_.stall = true;
              stall_hits_ = 0;
              diag::event(diag::EV_STALL, st_.sg);
              logf("[sg] STALL at %ld us: halted, position may be lost (re-zero)\n", (long)focuser.position());
            }
          } else {
            stall_hits_ = 0;
          }
        }
      }
    }
  }

  // Battery every 250 ms; cut-off latches until power-off, then the box sleeps (below).
  if (now - last_batt_ms_ >= 250) {
    last_batt_ms_ = now;
    BattState b = batt_.update(battery_pin_mv(), focuser.isMoving(), now);
    if (b == BattState::Cutoff && !(focuser.inhibits() & INH_BATTERY)) {
      focuser.setInhibit(INH_BATTERY, true);  // stops a move at once (position saved below, as suspect)
      padSend(padtx.abortAll());
      cutoff_ms_ = now ? now : 1;
      diag::event(diag::EV_BATT_CUTOFF, (int32_t)(batt_.volts() * 1000));
      logf("[batt] CUT-OFF at %.2f V: motor disabled, sleeping in %lu s\n", batt_.volts(),
           (unsigned long)(cfg::BATT_SLEEP_DELAY_MS / 1000));
    }
    // Driver answers (VM up, so the pack is in) but the divider reads nothing: the sense wire is off and the
    // mandatory cut-off is blind. Refuse moves until the reading comes back.
    if (b == BattState::Absent && hal.linkOk()) {
      if (!batt_absent_ms_) batt_absent_ms_ = now ? now : 1;
      if (now - batt_absent_ms_ >= cfg::BATT_SENSE_LOST_MS && !(focuser.inhibits() & INH_BATT_SENSE)) {
        focuser.setInhibit(INH_BATT_SENSE, true);
        diag::event(diag::EV_BATT_SENSE);
        logf("[batt] driver powered but no battery reading: sense wire? moves refused\n");
      }
    } else {
      batt_absent_ms_ = 0;
      if (focuser.inhibits() & INH_BATT_SENSE) focuser.setInhibit(INH_BATT_SENSE, false);
    }
  }

  // SharpCap autofocus: lock out box focus moves while an Alpaca client is driving, and for a while after, so a
  // touch between AF steps can't spoil the V-curve. STOP still works.
  if (focuser.isMoving() && focuser.lastSource() == Source::Alpaca) remote_ms_ = now ? now : 1;
  bool remote = remote_ms_ && now - remote_ms_ < cfg::REMOTE_LOCK_MS;
  if (remote != st_.remote_lock) { st_.remote_lock = remote; focuser.setInhibit(INH_REMOTE, remote); }

  // Position bookkeeping. Normal end: save as trusted. Any other end (fault, VM loss, cut-off, stall stop):
  // save the counter as SUSPECT, so the boot prompt offers only RE-ZERO.
  bool ended_ok = focuser.update();
  bool moving = focuser.isMoving();
  if (moving && !was_moving_) { store::markMoving(); diag::event(diag::EV_MOVE_START, focuser.position()); }
  if (was_moving_ && !moving) {
    bool ok = ended_ok && !st_.stall && !st_.pos_suspect;  // once suspect, only a re-zero makes it trusted again
    store::savePosition(focuser.position(), ok);
    diag::event(diag::EV_MOVE_END, ok);
    if (!ok) {
      st_.pos_suspect = true;
      // During auto-zero every move is "suspect" until the confirms agree; azFinish settles it: no log noise.
      if (az_.st == Az::Off) logf("[pos] move cut short at %ld us: position suspect, re-zero\n", (long)focuser.position());
    }
  }
  was_moving_ = moving;
  diag::tick(now, {batt_.volts(), moving, focuser.inhibits()});

  if (cutoff_ms_ && !moving && now - cutoff_ms_ >= cfg::BATT_SLEEP_DELAY_MS) power_down();
  azTick(now);
  podTick(now);

  // Pad link: heartbeat while held, host lines in.
  if (!net::padConnected()) padtx.linkLost();
  padSend(padtx.tick(now));
  std::string line;
  while (net::padReadLine(line)) {
    PadIn in = pad_parse_host(line);
    if (in.kind == PadIn::Rate) st_.pad_rate = in.rate;
    else if (in.kind == PadIn::Mount) st_.mount_ok = in.mount_ok;
    else if (in.kind == PadIn::Msg) strlcpy(st_.host_msg, in.text.c_str(), sizeof st_.host_msg);
    else if (in.kind == PadIn::Target && incoming_.size() < 120) incoming_.push_back(in.target);
    else if (in.kind == PadIn::TargetsEnd) {
      targets_.swap(incoming_);
      incoming_.clear();
      st_.targets_loading = false;
      ++st_.targets_gen;
    }
  }
  bool host = net::padConnected();
  if (host != st_.pad_host) diag::event(diag::EV_PAD_LINK, host);
  if (host && net::padGeneration() != pad_gen_) {  // new host (or a replaced connection): greet it
    pad_gen_ = net::padGeneration();
    padtx.linkLost();  // a slew held over the old link is not carried over: press again
    padSend(std::string("hello focuser ") + cfg::FW_VERSION);
  }
  if (!host) st_.mount_ok = false;
  st_.pad_host = host;

  st_.pos_us = focuser.position();
  st_.pos_mm = units::usteps_to_mm(st_.pos_us);
  st_.moving = focuser.isMoving();
  st_.approach = focuser.inApproach();
  st_.unsettled = focuser.unsettled();
  st_.settling = focuser.settling();
  st_.autozero = az_.st != Az::Off;
  st_.inhibits = focuser.inhibits();
  st_.driver_ok = hal.linkOk();
  st_.fault = (focuser.inhibits() & INH_DRIVER_FAULT) ? hal.faultText() : "";
  st_.batt = batt_.state();
  st_.batt_v = batt_.volts();
  st_.batt_pct = batt_.percent();
  st_.wifi_clients = net::clients();
  st_.alpaca_connected = alpacaDev.connected();
  st_.usb_host = ml_last_ms_ && now - ml_last_ms_ < cfg::MOONLITE_LINK_MS;
  if (now - temp_ms_ >= cfg::TEMP_READ_MS || !temp_ms_) {
    temp_ms_ = now ? now : 1;
    st_.temp_c = temperatureRead();  // STANDIN(D9): die temperature, not ambient
    moonlite.setTemperatureC(st_.temp_c);
  }
}

void App::applyGeometry() {
  units::set_mm_per_turn(s_.mm_per_turn);
  focuser.setLimits(units::mm_to_usteps(s_.soft_min_mm), units::mm_to_usteps(s_.soft_max_mm));
  focuser.setOvershoot(units::um_to_usteps(s_.overshoot_um));
  focuser.setApproachZone(units::mm_to_usteps(s_.approach_mm));
  // STANDIN(D17): approach speed is fixed in config; the approach current is a setting.
  hal.setApproach(cfg::APPROACH_USTEPS_S_DEFAULT, s_.approach_ma);
  hal.setStallThreshold(s_.stall_sg);
  alpacaDev.setZero(zeroUs());
}

void App::saveSettings() {
  store::saveSettings(s_);  // sanitises first: soft limits always stay inside the stops
  hal.setRunCurrent(s_.run_ma);
  applyGeometry();
  batt_.setCalibration(s_.batt_gain, s_.batt_offset_v);
  backlight_set(s_.backlight_pct);
  focuser.setInhibit(INH_TOUCH_LOCK, s_.touch_lock);
}

void App::refuse(MoveResult r) {
  if (r != MoveResult::Refused) { st_.last_refusal[0] = 0; return; }
  uint8_t i = focuser.inhibits();
  const char *why = (i & INH_BATTERY) ? "Battery cut-off" : (i & INH_BATT_SENSE) ? "No battery reading (sense wire?)"
                  : (i & INH_DRIVER_FAULT) ? "Driver fault"
                  : (i & INH_NO_DRIVER) ? "Driver not ready" : (i & INH_BOOT) ? "Answer the re-zero question"
                  : (i & INH_TOUCH_LOCK) ? "Touch lock is on" : (i & INH_REMOTE) ? "SharpCap is focusing"
                  : "Busy";
  strlcpy(st_.last_refusal, why, sizeof st_.last_refusal);
}

double App::jogStepUm() const { return cfg::JOG_STEPS_UM[s_.jog_index]; }
void App::jogTap(int dir, Source src) { refuse(focuser.moveBy(dir * units::um_to_usteps(jogStepUm()), src)); }
void App::holdStart(int dir, Source src) { refuse(focuser.holdStart(dir, src)); }
void App::holdEnd() { focuser.holdEnd(); }
void App::stop() {
  if (az_.st != Az::Off) az_.abort = true;
  focuser.halt();
  padSend(padtx.abortAll());
}
void App::setJogIndex(int i) {
  const uint8_t j = (uint8_t)constrain(i, 0, 2);
  if (j == s_.jog_index) return;  // pod knob at an end: no flash write per click
  s_.jog_index = j;
  saveSettings();
}

void App::gotoPreset(Preset p, Source src) {
  int32_t v = presetRef(s_, p);
  if (v != PRESET_UNSET) refuse(focuser.moveTo(v, src));
}
void App::storePreset(Preset p) { presetRef(s_, p) = focuser.position(); saveSettings(); }
bool App::presetSet(Preset p) const { return presetRef(const_cast<Settings &>(s_), p) != PRESET_UNSET; }
double App::presetMm(Preset p) const { return units::usteps_to_mm(presetRef(const_cast<Settings &>(s_), p)); }
void App::settle() { refuse(focuser.settleInward(Source::UI)); }
void App::moveToMm(double mm) { refuse(focuser.moveTo(units::mm_to_usteps(mm), Source::UI)); }

void App::bootKeep() {
  if (st_.pos_suspect) return;  // the UI hides KEEP; this is the backstop
  st_.boot_prompt = false;
  focuser.setInhibit(INH_BOOT, false);
}
void App::bootRezero() { rezeroHere(); bootKeep(); }
bool App::autoZero() {
  // The seek doesn't use the saved position, so it may answer the boot prompt. Any other hard inhibit refuses.
  if (focuser.inhibits() & (INH_HARD & ~INH_BOOT)) { refuse(MoveResult::Refused); return false; }
  bool was_boot = focuser.inhibits() & INH_BOOT;
  if (was_boot) focuser.setInhibit(INH_BOOT, false);
  if (!azStart(cfg::AUTOZERO_CONFIRMS, cfg::PROBE_RPS_DEFAULT, cfg::PROBE_MA_DEFAULT, cfg::PROBE_FRAC_DEFAULT)) {
    if (was_boot) focuser.setInhibit(INH_BOOT, true);
    strlcpy(st_.last_refusal, "Auto-zero refused", sizeof st_.last_refusal);
    return false;
  }
  st_.boot_prompt = false;
  st_.last_refusal[0] = 0;
  return true;
}
void App::rezeroHere() {
  if (focuser.rezero(zeroUs())) {
    store::savePosition(zeroUs(), true);
    st_.stall = false;
    st_.pos_suspect = false;
  }
}

// Button pod: look for it every POD_PROBE_MS, poll it every POD_POLL_MS. A few failed reads in a row = gone: any
// slew or hold it started is ended, and keys held when it comes back are ignored until released.
void App::podTick(uint32_t now) {
  static PodActions act(*this);
  if (!pod_addr_) {
    if (now - pod_probe_ms_ < cfg::POD_PROBE_MS && pod_probe_ms_) return;
    pod_probe_ms_ = now ? now : 1;
    pod_addr_ = podhw::probe((PodLed)pod_led_level(s_));  // re-applied on every re-detect
    if (pod_addr_) {
      pod_logic.reset();
      pod_logic.setKnobDrive(s_.knob_drive != 0);
      pod_fails_ = 0;
      st_.pod = true;
      logf("[pod] MCP23017 at 0x%02X\n", pod_addr_);
      diag::event(diag::EV_POD_FOUND, pod_addr_);
    }
    return;
  }
  if (now - pod_poll_ms_ < cfg::POD_POLL_MS) return;
  pod_poll_ms_ = now;
  PodSample smp;
  if (!podhw::read(smp)) {
    if (++pod_fails_ >= cfg::POD_FAIL_LIMIT) {
      pod_logic.lost(act);
      pod_addr_ = 0;
      pod_probe_ms_ = now ? now : 1;
      st_.pod = false;
      st_.pod_stuck = false;
      st_.pod_keys = 0;
      st_.pod_slew = 0;
      knob_pending_ = 0;
      logf("[pod] lost (no answer)\n");
      diag::event(diag::EV_POD_LOST);
    }
    return;
  }
  pod_fails_ = 0;
  const bool was_focus = pod_logic.knobFocus();
  pod_logic.update(smp, now, act);
  if (pod_logic.knobFocus() != was_focus) ++st_.pod_gen;
  st_.pod_knob_focus = pod_logic.knobFocus();
  if (pod_logic.stuck() && !st_.pod_stuck) logf("[pod] key stuck: action ended\n");
  st_.pod_stuck = pod_logic.stuck();
  st_.pod_act = pod_logic.activity();
  // Knob FOCUS mode: once the knob rests, send the clicks as one move (+ = out). Retargets a move in progress.
  if (knob_pending_ && now - knob_ms_ >= cfg::POD_KNOB_SETTLE_MS) {
    refuse(focuser.moveBy(knob_pending_ * units::um_to_usteps(knob_focus_um(s_)), Source::Pod));
    knob_pending_ = 0;
  }
  st_.pod_keys = pod_logic.pressed();
}

void App::padSend(const std::string &line) { net::padSend(line); }
void App::padPress(char d) { if (st_.pad_host) padSend(padtx.press(d, millis())); }
void App::padRelease() { padSend(padtx.release()); }
void App::padRate(int delta) { padSend(padtx.rate(delta)); }
void App::requestAutofocus(bool bahtinov) { padSend(padtx.autofocus(bahtinov)); }

void App::requestTargets() {
  if (!st_.pad_host) return;
  incoming_.clear();
  st_.targets_loading = true;
  padSend(padtx.requestTargets());
}

void App::gotoTarget(int id) { if (st_.pad_host) padSend(padtx.gotoTarget(id)); }

void App::setBacklight(uint8_t pct) { s_.backlight_pct = pct; saveSettings(); }
char App::podMenuPop() {
  if (!pod_menu_n_) return 0;
  const char e = pod_menu_q_[0];
  for (uint8_t i = 1; i < pod_menu_n_; ++i) pod_menu_q_[i - 1] = pod_menu_q_[i];
  --pod_menu_n_;
  return e;
}
void App::setPodMenu(bool open) { pod_logic.setMenu(open); }
void App::setKnobDrive(bool on) {
  if ((s_.knob_drive != 0) == on) return;
  s_.knob_drive = on ? 1 : 0;
  pod_logic.setKnobDrive(on);
  knob_pending_ = 0;
  saveSettings();
}
void App::setKnobUm(int delta) {
  constexpr int N = (int)sizeof cfg::KNOB_FOCUS_UM_CHOICES;
  int i = 0;
  while (i < N - 1 && cfg::KNOB_FOCUS_UM_CHOICES[i] < knob_focus_um(s_)) ++i;  // nearest choice at or above
  i = constrain(i + delta, 0, N - 1);
  if (cfg::KNOB_FOCUS_UM_CHOICES[i] == knob_focus_um(s_)) return;
  s_.knob_um = cfg::KNOB_FOCUS_UM_CHOICES[i];
  saveSettings();
}
// Pod interior LEDs (Setup page): 0 off, 1 dim, 2 bright. Applied now if the pod is there, and at every detect.
void App::setPodLed(uint8_t level) {
  pod_led_set(s_, level);
  saveSettings();
  if (pod_addr_ && !podhw::setLed((PodLed)pod_led_level(s_))) logf("[pod] LED level not applied\n");
}
void App::setTouchLock(bool on) { s_.touch_lock = on; saveSettings(); }
void App::setUsbMode(uint8_t mode) {
  s_.usb_mode = mode == USB_MOONLITE ? USB_MOONLITE : USB_LOGS;
  saveSettings();
  useUsbFor(s_.usb_mode == USB_MOONLITE);
}
void App::setPadLink(bool on) {
  s_.pad_link = on ? 1 : 0;
  saveSettings();
  st_.pad_link = on;
  if (!on) padSend(padtx.abortAll());  // stop any slew still held over the link before it closes
  net::setPadEnabled(on);
  logf("[pad] pad link %s\n", on ? "on" : "off");
}
void App::useUsbFor(bool ml) {
  if (ml) {
    st_.usb_moonlite = true;
    log_usb(false);
    logf("[usb] Moonlite on USB: logs on P1 only\n");
  } else {
    st_.usb_moonlite = false;
    log_usb(true);
    logf("[usb] logs on USB\n");
  }
}

// ================= USB serial: Moonlite frames + text commands =================
// ":...#" frames are Moonlite (lib/core/moonlite.h). The first frame switches the port to Moonlite for this session
// (logs off on USB) even if the saved mode is Logs; the saved mode (Setup) does it from boot, which is the reliable
// way (no stale log text in the buffer when the driver opens the port). A text command line switches back to
// logs for this session (a person at a terminal, not a driver).
// Text commands, one line each. Bench use only; tools/autozero_test.py drives "az".
//   az <cycles> [rps] [mA] [frac]   auto-zero TEST: seek the stop from anywhere (zero there), then <cycles>
//                                   confirm probes
//   az stop                         abort (the STOP key does the same)
//   diag [clear|hb on|hb off]       shutdown diagnostics: boot history, last session; heartbeat on/off
//   help
void App::pollSerial() {
  usb_poll();
  std::string reply;
  while (Serial.available() > 0) {
    char c = (char)Serial.read();
    if (ser_buf_.empty() && moonlite.feed(c, reply)) {  // Moonlite owns ':' ... '#'
      if (!reply.empty()) { usb_write(reply.c_str()); reply.clear(); }
      continue;
    }
    if (c == '\r' || c == '\n') {
      if (!ser_buf_.empty()) {
        if (st_.usb_moonlite) useUsbFor(false);
        serialCommand(ser_buf_);
        ser_buf_.clear();
      }
    } else if (ser_buf_.size() < 80) {
      ser_buf_ += c;
    }
  }
  if (moonlite.frames() != ml_frames_seen_) {
    ml_frames_seen_ = moonlite.frames();
    const uint32_t now = millis();
    ml_last_ms_ = now ? now : 1;
    if (!st_.usb_moonlite) useUsbFor(true);
  }
  if (moonlite.syncsIgnored() != ml_syncs_seen_) {
    ml_syncs_seen_ = moonlite.syncsIgnored();
    logf("[usb] Moonlite sync (:SP) ignored: zero is set by AUTO-ZERO / RE-ZERO on the box\n");
  }
}

void App::serialCommand(const std::string &line) {
  char cmd[16] = "", arg1[16] = "";
  double rps = cfg::PROBE_RPS_DEFAULT;
  unsigned ma = cfg::PROBE_MA_DEFAULT;
  float frac = cfg::PROBE_FRAC_DEFAULT;
  int n = sscanf(line.c_str(), "%15s %15s %lf %u %f", cmd, arg1, &rps, &ma, &frac);
  if (n >= 1 && strcmp(cmd, "diag") == 0) {
    const char *rest = line.c_str() + 4;
    while (*rest == ' ') ++rest;
    diag::serialCommand(rest);
    return;
  }
  if (n >= 1 && strcmp(cmd, "az") == 0) {
    if (n >= 2 && strcmp(arg1, "stop") == 0) { az_.abort = true; focuser.halt(); return; }
    int cycles = n >= 2 ? atoi(arg1) : 0;
    azStart(cycles, rps, (uint16_t)ma, frac);
    return;
  }
  logf("[cmd] commands: az <cycles> [rps %.2f] [mA %u] [frac %.2f] | az stop | diag [clear | hb on | hb off]\n",
       cfg::PROBE_RPS_DEFAULT,
       (unsigned)cfg::PROBE_MA_DEFAULT, cfg::PROBE_FRAC_DEFAULT);
}

bool App::azStart(int cycles, double rps, uint16_t ma, float frac) {
  if (az_.st != Az::Off) { logf("AZERR,already running\n"); return false; }
  if (cycles < 1 || cycles > cfg::PROBE_CYCLES_MAX) { logf("AZERR,cycles 1..%d\n", cfg::PROBE_CYCLES_MAX); return false; }
  if (rps < 0.02 || rps > 0.5 || ma < 100 || ma > cfg::RUN_MA_MAX || frac < 0.05f || frac > 0.95f) {
    logf("AZERR,limits: rps 0.02-0.5, mA 100-%u, frac 0.05-0.95\n", (unsigned)cfg::RUN_MA_MAX);
    return false;
  }
  if (focuser.isMoving() || (focuser.inhibits() & INH_HARD)) {
    logf("AZERR,not ready (moving, or inhibited 0x%02x: answer the boot prompt / check the driver)\n",
         focuser.inhibits());
    return false;
  }
  az_ = AzRun{};
  az_.cycles = cycles;
  az_.rps = rps;
  az_.ma = ma;
  az_.frac = frac;
  // Seek first: from here, inward up to SEEK_MAX_MM, regardless of the saved position.
  az_.seek = true;
  az_.limit_us = focuser.position() - units::mm_to_usteps(cfg::SEEK_MAX_MM);
  az_.start_us = 0;  // set from the seek zero
  logf("AZBEGIN,cycles %d,rps %.3f,mA %u,frac %.2f,seek %.1f mm,start +%.2f mm,overtravel %.2f mm,"
       "um_per_ustep %.5f\n",
       cycles, rps, (unsigned)ma, frac, cfg::SEEK_MAX_MM, cfg::PROBE_START_MM, cfg::PROBE_OVERTRAVEL_MM,
       units::um_per_ustep());
  diag::event(diag::EV_AZ_START, cycles);
  st_.pos_suspect = true;  // the counter is not trusted until the seek and its confirms agree
  az_.st = Az::Settle;
  az_.t_ms = millis();
  return true;
}

void App::azFinish(const char *why) {
  applyGeometry();  // restore the approach speed/current the probe borrowed
  int n = (int)az_.trips.size();
  double mean = 0, var = 0;
  int32_t lo = 0, hi = 0;
  for (int i = 0; i < n; ++i) {
    mean += az_.trips[i];
    lo = i ? std::min(lo, az_.trips[i]) : az_.trips[i];
    hi = i ? std::max(hi, az_.trips[i]) : az_.trips[i];
  }
  if (n) mean /= n;
  for (int i = 0; i < n; ++i) var += (az_.trips[i] - mean) * (az_.trips[i] - mean);
  double sd = n > 1 ? std::sqrt(var / (n - 1)) : 0;
  // Seek = coarse find; the confirms define the zero (the author, 11-19): zero = their mean, pass = their range.
  double range_um = n ? units::usteps_to_um(hi - lo) : 0.0;
  int32_t shift = n ? (int32_t)std::lround(mean) - zeroUs() : 0;  // confirms' mean relative to the seek zero
  bool ok = az_.seek_ok && n >= 2 && az_.no_trip == 0 && range_um <= cfg::PROBE_CONFIRM_UM &&
            strcmp(why, "done") == 0 && !focuser.isMoving();
  logf("AZSUM,%s,trips %d,no_trip %d,mean %.4f mm,sd %.2f um,range %.2f um,mean-vs-seek %.1f um,%s\n", why, n,
       az_.no_trip, units::usteps_to_mm((int32_t)std::lround(mean)), units::usteps_to_um(1) * sd, range_um,
       units::usteps_to_um(shift), ok ? "ZERO CONFIRMED (zero = mean of the confirms)" : "zero NOT confirmed");
  if (ok) {
    focuser.rezero(focuser.position() - shift);  // move the counter so the confirms' mean reads as the zero
    st_.pos_suspect = false;
    st_.stall = false;
    store::savePosition(focuser.position(), true);
  } else {
    st_.pos_suspect = true;  // re-zero (or run az again) before trusting the position
  }
  az_.st = Az::Off;
  diag::event(diag::EV_AZ_END, ok);
}

void App::azTick(uint32_t now) {
  if (az_.st == Az::Off) return;
  if (az_.abort) {
    focuser.abortMove();
    azFinish("aborted");
    return;
  }
  if (focuser.inhibits() & INH_HARD) {
    focuser.abortMove();
    azFinish("inhibited");
    return;
  }
  switch (az_.st) {
    case Az::ToStart:
      if (!focuser.isMoving()) { az_.st = Az::Settle; az_.t_ms = now; }
      break;
    case Az::Settle:
      if (now - az_.t_ms >= 300) {
        hal.setApproach((uint32_t)std::lround(az_.rps * cfg::USTEPS_PER_TURN), az_.ma);
        {
          // Average SG over one electrical cycle (see cfg::USTEPS_PER_ECYCLE).
          double us_per_s = az_.rps * cfg::USTEPS_PER_TURN;
          long n = std::lround(cfg::USTEPS_PER_ECYCLE / us_per_s * 1000.0 / cfg::PROBE_SAMPLE_MS);
          if (n < 1) n = 1;
          if (n > 16) n = 16;
          az_det_.setConfig({cfg::PROBE_WARMUP_MS, cfg::PROBE_BASELINE_N, az_.frac, cfg::PROBE_CONSEC, (uint8_t)n});
          if (az_.cycle == 0) logf("[az] SG averaged over %ld samples (one electrical cycle)\n", n);
        }
        az_det_.reset(now);
        MoveResult r = focuser.probe(az_.limit_us, Source::Internal);
        if (r != MoveResult::Started) { logf("AZERR,probe refused (%d)\n", (int)r); azFinish("refused"); return; }
        az_.st = Az::Probe;
        az_.t_ms = az_.last_sample = now;
        if (!az_.seek) ++az_.cycle;
      }
      break;
    case Az::Probe: {
      bool ended = !focuser.isMoving();
      if (!ended && now - az_.last_sample >= cfg::PROBE_SAMPLE_MS) {
        az_.last_sample = now;
        uint16_t sg = hal.sgResult();
        int32_t pos = focuser.position();
        logf("AZT,%d,%lu,%ld,%u\n", az_.cycle, (unsigned long)(now - az_.t_ms), (long)pos, sg);
        // Only at probe speed: SG falls as the speed falls, so the ramp into the limit must not count.
        bool at_speed = hal.atSpeed((uint32_t)std::lround(az_.rps * cfg::USTEPS_PER_TURN));
        if (at_speed && az_det_.sample(sg, now)) {
          focuser.abortMove();
          if (az_.seek) {
            az_.seek_counted = pos;
            az_.st = Az::SeekStop;
            logf("[az] seek tripped at counter %ld (sg %u, base %.0f)\n", (long)pos, sg, az_det_.baseline());
            return;
          }
          az_.trips.push_back(pos);
          logf("AZ,%d,TRIP,%ld,%.4f,base %.0f,sg %u,min %u\n", az_.cycle, (long)pos, units::usteps_to_mm(pos),
               az_det_.baseline(), sg, az_det_.minSg());
          ended = true;
        } else if (az_det_.blind()) {
          logf("AZERR,SG baseline ~0 at %.3f rps / %u mA: no detection possible, try faster or more current\n",
               az_.rps, (unsigned)az_.ma);
          focuser.abortMove();
          azFinish("blind");
          return;
        }
      } else if (ended && !az_det_.tripped() && az_.seek) {
        logf("AZ,0,SEEKFAIL,%ld,%.4f,base %.0f,min %u (no stall within %.1f mm)\n", (long)focuser.position(),
             units::usteps_to_mm(focuser.position()), az_det_.baseline(), az_det_.minSg(), cfg::SEEK_MAX_MM);
        applyGeometry();
        azFinish("seek failed");
        return;
      } else if (ended && !az_det_.tripped()) {
        ++az_.no_trip;
        logf("AZ,%d,NOTRIP,%ld,%.4f,base %.0f,min %u (reached the %.1f mm overtravel limit)\n", az_.cycle,
             (long)focuser.position(), units::usteps_to_mm(focuser.position()), az_det_.baseline(), az_det_.minSg(),
             cfg::PROBE_OVERTRAVEL_MM);
      }
      if (ended) {
        applyGeometry();
        if (az_.cycle >= az_.cycles) {
          refuse(focuser.moveTo(az_.start_us, Source::Internal));  // leave it off the stop
          az_.st = Az::Final;  // finish once idle (re-zeroing needs the motor stopped)
        } else {
          az_.st = Az::ToStart;
          refuse(focuser.moveTo(az_.start_us, Source::Internal));
        }
      }
      break;
    }
    case Az::Final:
      if (!focuser.isMoving()) azFinish("done");
      break;
    case Az::SeekStop:
      if (!focuser.isMoving()) {
        applyGeometry();
        focuser.rezero(zeroUs());  // the seek trip is the zero (bottom-stop setting)
        az_.seek = false;
        az_.seek_ok = true;
        az_.start_us = zeroUs() + units::mm_to_usteps(cfg::PROBE_START_MM);
        az_.limit_us = zeroUs() - units::mm_to_usteps(cfg::PROBE_OVERTRAVEL_MM);
        logf("AZ,0,SEEK,%ld,%.4f,counter was %ld (%.3f mm)\n", (long)zeroUs(), units::usteps_to_mm(zeroUs()),
             (long)az_.seek_counted, units::usteps_to_mm(az_.seek_counted));
        az_.st = Az::ToStart;
        refuse(focuser.moveTo(az_.start_us, Source::Internal));
      }
      break;
    default:
      break;
  }
}

