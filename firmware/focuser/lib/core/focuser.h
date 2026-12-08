// Focuser state machine. Owns "where are we, where are we going, may we move".
// Hardware sits behind IStepper; everything here is unit-tested on the laptop.
// Single-threaded: call every API from the main loop only.
#pragma once
#include <cstdint>
#include "planner.h"

struct IStepper {
  virtual ~IStepper() = default;
  virtual void enable(bool on) = 0;         // on = driver EN low (coils powered)
  virtual void moveTo(int32_t abs_usteps) = 0;
  virtual bool running() = 0;
  virtual void stop() = 0;                  // decelerate to a stop
  virtual void forceStop() = 0;             // immediate (fault / cut-off)
  virtual int32_t position() = 0;
  virtual void setPosition(int32_t usteps) = 0;
  // Approach mode near the ends: slow speed and reduced current (a torque cap). Called only while stopped.
  virtual void setSlow(bool slow) = 0;
  // Hold-to-drive uses its own (lower) cruise speed. Takes effect at the next setSlow(). Called only while stopped.
  virtual void setHoldSpeed(bool hold) { (void)hold; }
  // Called right before every new move (not between legs). The real driver re-checks that the TMC2209 still
  // holds our configuration (a VM dip resets it to 8 µsteps and pot current). false = refuse the move.
  virtual bool readyToRun() { return true; }
};

enum class FState : uint8_t { Idle, Moving, Stopping };

// Why moves are refused. Several can be active at once (bit flags).
enum Inhibit : uint8_t {
  INH_NONE = 0,
  INH_NO_DRIVER = 1,    // TMC2209 UART version check failed (no link or no VM)
  INH_DRIVER_FAULT = 2, // DRV_STATUS short / over-temperature / charge-pump undervoltage
  INH_BATTERY = 4,      // cut-off reached (latched by the caller until power-off)
  INH_BOOT = 8,         // boot re-zero prompt not answered yet
  INH_TOUCH_LOCK = 16,  // UI only; network commands and the button pod still allowed
  INH_BATT_SENSE = 32,  // driver answers (pack in) but the battery divider reads nothing: cut-off can't work
  INH_REMOTE = 64,      // UI and pod: an Alpaca client (SharpCap autofocus) is driving; STOP still works
};
constexpr uint8_t INH_HARD = INH_NO_DRIVER | INH_DRIVER_FAULT | INH_BATTERY | INH_BOOT | INH_BATT_SENSE;

// Pod = the wired button pod: like UI, but touch lock doesn't apply (it locks the screen, not the buttons).
enum class Source : uint8_t { UI, Alpaca, Pad, Internal, Pod };
enum class MoveResult : uint8_t { Started, NoMove, Refused, Clamped };

class Focuser {
 public:
  explicit Focuser(IStepper &st) : st_(st) {}

  void begin(int32_t saved_position);
  void setOvershoot(int32_t usteps) { overshoot_ = usteps; }
  void setLimits(int32_t min_us, int32_t max_us) { min_ = min_us; max_ = max_us; }
  // Any leg heading toward a soft limit and ending within `zone` of it runs its last part slow
  // (split at the zone boundary). 0 = off.
  void setApproachZone(int32_t zone_us) { zone_ = zone_us < 0 ? 0 : zone_us; }
  bool inApproach() const { return slow_; }

  // Planned moves: final leg always inward (see planner.h).
  MoveResult moveTo(int32_t target, Source src);
  MoveResult moveBy(int32_t delta, Source src) { return moveTo(target_or_pos() + delta, src); }
  // Hold-to-drive: one continuous leg toward a soft limit. dir > 0 = outward.
  // holdEnd(): stops; after an outward hold it settles (out by overshoot, back to the stop point).
  MoveResult holdStart(int dir, Source src);
  void holdEnd();
  // Out by overshoot and back to the current position, so the last motion is inward.
  MoveResult settleInward(Source src);
  void halt();                              // decelerate, drop the rest of the plan, driver off when stopped
  void abortMove();                         // stop NOW (no ramp): jam / probe trip. Position may be off by a few steps
  // Probe move (auto-zero test only): one slow leg (setSlow(true) the whole way) that IGNORES the soft limits, so
  // it can reach the bottom stop. No inward finish. The caller stops it (abortMove) when the load detector trips;
  // `target` is the hard travel limit if nothing trips. Refused like any move by hard inhibits.
  MoveResult probe(int32_t target, Source src);
  bool isProbing() const { return probing_; }
  bool rezero(int32_t here);                // only while idle; sets the counter, no motion

  void setInhibit(uint8_t flag, bool on);   // a hard inhibit stops any move immediately
  uint8_t inhibits() const { return inhibit_; }

  // Call every loop. Returns true once when motion ends (caller saves the position).
  bool update();

  bool isMoving() const { return state_ != FState::Idle; }
  FState state() const { return state_; }
  bool unsettled() const { return unsettled_; } // last motion ended on an outward leg
  // On the inward finish of a two-leg move (out past the target, now coming back in): the UI shows SETTLING.
  bool settling() const { return state_ == FState::Moving && !holding_ && plan_.n == 2 && leg_ == 1; }
  Source lastSource() const { return src_; }    // who started the move in progress / the last one
  int32_t position() { return st_.position(); }
  int32_t target() const { return plan_.target; }
  int32_t softMin() const { return min_; }
  int32_t softMax() const { return max_; }

 private:
  bool allowed(Source src) const;
  int32_t target_or_pos() { return isMoving() ? plan_.target : st_.position(); }
  MoveResult start(const Plan &p);
  void driveTo(int32_t to);   // one leg, split for the approach zone
  void finish();

  IStepper &st_;
  FState state_ = FState::Idle;
  Plan plan_{};
  int leg_ = 0;
  int32_t overshoot_ = 0, min_ = 0, max_ = 0;
  uint8_t inhibit_ = INH_NONE;
  bool unsettled_ = false;
  bool leg_outward_ = false;    // direction of the leg in progress
  bool holding_ = false;        // hold-to-drive leg in progress
  int hold_dir_ = 0;
  bool settle_after_ = false;   // settle once the hold stop completes
  bool pending_ = false;        // retarget requested mid-move
  int32_t pending_target_ = 0;
  int32_t zone_ = 0;
  bool slow_ = false;
  Source src_ = Source::Internal;
  bool has_sub_ = false;        // the slow remainder of a split leg is still to run
  int32_t sub_to_ = 0;
  bool probing_ = false;
};
