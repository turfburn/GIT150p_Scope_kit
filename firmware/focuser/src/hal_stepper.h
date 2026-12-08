// TMC2209 (UART config + fault status) and FastAccelStepper step generation, as an IStepper.
#pragma once
#include <Arduino.h>
#include "config.h"
#include "focuser.h"

class HalStepper : public IStepper {
 public:
  // Sets up pins (EN high first), the UART and the step engine. Returns true if the TMC2209 answers.
  bool begin(uint16_t run_ma);
  bool linkOk() const { return link_ok_; }
  bool checkLink();                     // re-read the version (e.g. after VM comes on)
  void setRunCurrent(uint16_t ma);
  // Approach mode (near the ends): slower and at a lower current, which caps the torque into a stop.
  void setApproach(uint32_t usteps_s, uint16_t ma) { appr_speed_ = usteps_s; appr_ma_ = ma; }
  void setSlow(bool slow) override;
  void setHoldSpeed(bool hold) override { hold_ = hold; }
  // StallGuard4 load reading (0 = high load / stall .. 510 = no load). 0xFFFF if unavailable.
  uint16_t sgResult();
  uint32_t cruise() const { return hold_ ? cfg::HOLD_SPEED_USTEPS_S : cfg::MAX_SPEED_USTEPS_S; }
  bool cruising();                      // running at >= 90 % of MAX_SPEED (steady SG; jam check only here)
  bool atSpeed(uint32_t usteps_s);      // running at >= 90 % of this speed (probe: ignore SG while ramping)
  void setStallThreshold(uint8_t sgthrs);
  // Fault bits from DRV_STATUS (0 = fine). Text for the UI in faultText(). moving: a driver reset found mid-move
  // is a fault (it re-configures either way).
  uint32_t pollFault(bool moving);
  bool readyToRun() override;           // before each move: version, reset flag, config read-back
  const char *faultText() const { return fault_text_; }

  void enable(bool on) override;
  void moveTo(int32_t abs_usteps) override;
  bool running() override;
  void stop() override;
  void forceStop() override;
  int32_t position() override;
  void setPosition(int32_t usteps) override;

 private:
  void configure();
  bool configOk();
  bool link_ok_ = false;
  uint8_t read_fails_ = 0;
  uint16_t run_ma_ = 0, appr_ma_ = 0;
  uint32_t appr_speed_ = 0;
  bool slow_ = false;
  bool hold_ = false;  // hold-to-drive: HOLD_SPEED instead of MAX_SPEED (not in approach mode)
  char fault_text_[48] = "";
};
