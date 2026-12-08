#include "hal_stepper.h"
#include <FastAccelStepper.h>
#include <TMCStepper.h>
#include "config.h"
#include "hal_board.h"

// UNCERTAIN(D11): FastAccelStepper on Arduino-ESP32 3.x / S3 (pioarduino). Fallback if it misbehaves:
// AccelStepper driven from a 50 µs esp_timer (allowed dependency). Don't build both.
static FastAccelStepperEngine engine;
static FastAccelStepper *stp = nullptr;
static TMC2209Stepper drv(&Serial1, cfg::R_SENSE_OHM, cfg::TMC_ADDR);

bool HalStepper::begin(uint16_t run_ma) {
  pinMode(pins::EN, OUTPUT);
  digitalWrite(pins::EN, HIGH);  // driver off before anything else
  Serial1.begin(115200, SERIAL_8N1, pins::TMC_RX, pins::TMC_TX);
  engine.init();
  stp = engine.stepperConnectToPin(pins::STEP);
  if (stp) {
    // Position counts up when DIR is high; config decides whether high is outward (U10).
    stp->setDirectionPin(pins::DIR, cfg::DIR_HIGH_IS_OUTWARD);
    stp->setSpeedInHz(cfg::MAX_SPEED_USTEPS_S);
    stp->setAcceleration(cfg::ACCEL_USTEPS_S2);
    stp->setLinearAcceleration(cfg::ACCEL_SOFT_USTEPS);
  }
  run_ma_ = run_ma;
  return checkLink();
}

// Writes every register we depend on. The TMC2209 loses them whenever VM drops (GSTAT.reset), so this runs
// on every link-up and after any driver reset, not just at boot.
void HalStepper::configure() {
  drv.pdn_disable(true);       // UART owns the PDN pin
  drv.mstep_reg_select(true);  // microsteps from the register
  drv.I_scale_analog(false);   // current from the register, not the pot
  drv.toff(5);
  drv.blank_time(24);
  drv.microsteps(cfg::MICROSTEPS);
  drv.en_spreadCycle(false);   // StealthChop
  drv.pwm_autoscale(true);
  // UNCERTAIN(D18): StallGuard4 (StealthChop) reports SG_RESULT only above TCOOLTHRS speed; set the
  // threshold wide open so readings exist at our slow speeds. Whether they are meaningful at 0.25 rev/s
  // is exactly what the bench log must show.
  drv.TCOOLTHRS(0xFFFFF);
  setRunCurrent(run_ma_);      // clamps; hold current 0
  setSlow(slow_);              // approach mode may lower it again
  drv.GSTAT(0x07);             // write-1-to-clear reset / drv_err / uv_cp
}

bool HalStepper::checkLink() {
  drv.begin();
  link_ok_ = drv.version() == cfg::TMC_VERSION;
  if (link_ok_) configure();
  logf("[tmc] version check %s\n", link_ok_ ? "OK" : "FAILED (UART wiring, or VM off)");
  return link_ok_ && stp;
}

void HalStepper::setRunCurrent(uint16_t ma) {
  run_ma_ = constrain(ma, cfg::RUN_MA_MIN, cfg::RUN_MA_MAX);
  if (link_ok_ && !slow_) drv.rms_current(run_ma_, 0.0f);  // hold current 0: the thread self-locks
}

void HalStepper::setSlow(bool slow) {
  slow_ = slow;
  if (!stp) return;
  uint32_t v = slow && appr_speed_ ? appr_speed_ : cruise();
  stp->setSpeedInHz(v);
  uint16_t ma = slow && appr_ma_ ? min(appr_ma_, run_ma_) : run_ma_;
  if (link_ok_) drv.rms_current(ma, 0.0f);
}

uint16_t HalStepper::sgResult() { return link_ok_ ? drv.SG_RESULT() : 0xFFFF; }

bool HalStepper::cruising() {
  if (!stp || !stp->isRunning() || slow_) return false;
  int32_t mhz = stp->getCurrentSpeedInMilliHz();
  if (mhz < 0) mhz = -mhz;
  return (int64_t)mhz >= (int64_t)cruise() * 900;  // mHz: 90 % of this move's cruise speed
}

bool HalStepper::atSpeed(uint32_t usteps_s) {
  if (!stp || !stp->isRunning()) return false;
  int32_t mhz = stp->getCurrentSpeedInMilliHz();
  if (mhz < 0) mhz = -mhz;
  return (int64_t)mhz >= (int64_t)usteps_s * 900;  // mHz: 90 %
}

void HalStepper::setStallThreshold(uint8_t sgthrs) { if (link_ok_) drv.SGTHRS(sgthrs); }

// GCONF bits we rely on (TMC2209 datasheet): I_scale_analog = bit 0, pdn_disable = bit 6, mstep_reg_select = bit 7.
// CHOPCONF.MRES (bits 24..27): 16 microsteps = 4.
bool HalStepper::configOk() {
  uint32_t g = drv.GCONF();
  uint32_t c = drv.CHOPCONF();
  if (g == 0xFFFFFFFF || c == 0xFFFFFFFF) return false;
  bool gconf = !(g & 0x01) && (g & 0x40) && (g & 0x80);
  bool mres = ((c >> 24) & 0x0F) == 4;
  static_assert(cfg::MICROSTEPS == 16, "configOk() checks MRES = 4 (16 microsteps)");
  return gconf && mres;
}

bool HalStepper::readyToRun() {
  if (!link_ok_ || !stp) return false;
  if (drv.version() != cfg::TMC_VERSION) {
    link_ok_ = false;
    strlcpy(fault_text_, "driver not responding", sizeof fault_text_);
    logf("[tmc] move refused: driver stopped answering\n");
    return false;
  }
  if (drv.GSTAT() & 0x01) {  // reset since the last poll (VM dip): power-on defaults until re-applied
    logf("[tmc] driver reset found before a move: re-configuring\n");
    configure();
  }
  if (!configOk()) {  // the writes didn't land: don't move on pot current / 8 microsteps
    link_ok_ = false;
    logf("[tmc] move refused: driver configuration not confirmed (GCONF/CHOPCONF read-back)\n");
    return false;
  }
  return true;
}

uint32_t HalStepper::pollFault(bool moving) {
  if (!link_ok_) { strlcpy(fault_text_, "driver not responding", sizeof fault_text_); return 1; }
  // VM lost (pack out, switch off): the driver stops answering. App sees linkOk() false and retries.
  if (drv.version() != cfg::TMC_VERSION) {
    link_ok_ = false;
    logf("[tmc] driver stopped answering (VM off?)\n");
    strlcpy(fault_text_, "driver not responding", sizeof fault_text_);
    return 1;
  }
  // VM dipped and came back: registers are at power-on defaults (8 usteps, pot current). Re-apply. Mid-move this
  // is a fault: some steps ran at the wrong microstep size, so the move stops and the position is suspect.
  if (drv.GSTAT() & 0x01) {
    configure();
    if (moving) {
      logf("[tmc] driver reset mid-move (VM dip): stopped, position suspect\n");
      strlcpy(fault_text_, "driver reset mid-move (VM dip)", sizeof fault_text_);
      return 1;
    }
    logf("[tmc] driver reset (VM dip): re-configured\n");
  }
  uint32_t s = drv.DRV_STATUS();
  if (s == 0xFFFFFFFF) {  // one bad UART read is noise; two in a row is a fault
    if (++read_fails_ < 2) return 0;
    strlcpy(fault_text_, "driver UART read failed", sizeof fault_text_);
    return 1;
  }
  read_fails_ = 0;
  const char *t = "";
  if (drv.ot()) t = "driver over-temperature";
  else if (drv.s2ga() || drv.s2gb()) t = "motor short to GND";
  else if (drv.s2vsa() || drv.s2vsb()) t = "motor short (low side)";
  // STUB(D16): uv_cp (charge-pump undervoltage) is in GSTAT, not DRV_STATUS; add once the bench shows how VM loss looks.
  strlcpy(fault_text_, t, sizeof fault_text_);
  return *t ? 1 : 0;
}

void HalStepper::enable(bool on) { digitalWrite(pins::EN, on ? LOW : HIGH); }
void HalStepper::moveTo(int32_t a) { if (stp) stp->moveTo(a); }
bool HalStepper::running() { return stp && stp->isRunning(); }
void HalStepper::stop() { if (stp) stp->stopMove(); }
void HalStepper::forceStop() { if (stp) stp->forceStop(); }
int32_t HalStepper::position() { return stp ? stp->getCurrentPosition() : 0; }
void HalStepper::setPosition(int32_t p) { if (stp) stp->setCurrentPosition(p); }
