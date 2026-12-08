#include "focuser.h"

void Focuser::begin(int32_t saved_position) {
  st_.enable(false);  // EN high until a move needs the coils
  st_.setPosition(saved_position);
  plan_ = Plan{};
  plan_.target = saved_position;
  state_ = FState::Idle;
}

bool Focuser::allowed(Source src) const {
  if (inhibit_ & INH_HARD) return false;
  if ((inhibit_ & INH_TOUCH_LOCK) && src == Source::UI) return false;
  if ((inhibit_ & INH_REMOTE) && (src == Source::UI || src == Source::Pod)) return false;
  return true;
}

MoveResult Focuser::start(const Plan &p) {
  plan_ = p;
  if (plan_.n == 0) return plan_.clamped ? MoveResult::Clamped : MoveResult::NoMove;
  if (!st_.readyToRun()) {  // driver not confirmed configured: no move; the app's link retry clears this
    inhibit_ |= INH_NO_DRIVER;
    plan_ = Plan{};
    plan_.target = st_.position();
    holding_ = false;
    return MoveResult::Refused;
  }
  leg_ = 0;
  st_.enable(true);
  leg_outward_ = plan_.leg[0] > st_.position();
  driveTo(plan_.leg[0]);
  state_ = FState::Moving;
  return plan_.clamped ? MoveResult::Clamped : MoveResult::Started;
}

void Focuser::driveTo(int32_t to) {
  int32_t from = st_.position();
  has_sub_ = false;
  bool slow = probing_;          // a probe runs slow the whole way, no zone split
  if (zone_ > 0 && !probing_) {
    // Heading inward toward the soft min, or outward toward the soft max (incl. the overshoot excursion).
    int32_t b = to < from ? min_ + zone_ : max_ - zone_;
    bool into_zone = to < from ? to < b : to > b;
    bool before_zone = to < from ? from > b : from < b;
    if (into_zone && before_zone) { has_sub_ = true; sub_to_ = to; to = b; }  // fast to the boundary, then slow
    else if (into_zone) slow = true;                                       // already inside: all slow
  }
  slow_ = slow;
  st_.setHoldSpeed(holding_);
  st_.setSlow(slow);
  st_.moveTo(to);
}

MoveResult Focuser::moveTo(int32_t target, Source src) {
  if (!allowed(src)) return MoveResult::Refused;
  if (src != Source::Internal) src_ = src;
  if (isMoving()) {
    // New target mid-move: stop first, then plan from where we actually stopped.
    pending_ = true;
    pending_target_ = target;
    holding_ = false;
    has_sub_ = false;
    settle_after_ = false;
    if (state_ == FState::Moving) { st_.stop(); state_ = FState::Stopping; }
    return MoveResult::Started;
  }
  return start(plan_move(st_.position(), target, overshoot_, min_, max_));
}

MoveResult Focuser::holdStart(int dir, Source src) {
  if (!allowed(src)) return MoveResult::Refused;
  if (isMoving()) return MoveResult::Refused;  // UI stops first; keeps this simple
  Plan p;
  p.n = 1;
  p.leg[0] = p.target = dir > 0 ? max_ : min_;
  if (p.leg[0] == st_.position()) return MoveResult::NoMove;
  src_ = src;
  holding_ = true;
  hold_dir_ = dir;
  return start(p);
}

void Focuser::holdEnd() {
  if (!holding_) return;
  holding_ = false;
  has_sub_ = false;
  settle_after_ = hold_dir_ > 0;
  if (state_ == FState::Moving) { st_.stop(); state_ = FState::Stopping; }
}

MoveResult Focuser::settleInward(Source src) {
  if (!allowed(src)) return MoveResult::Refused;
  if (isMoving()) return MoveResult::Refused;
  if (src != Source::Internal) src_ = src;
  Plan p;
  int32_t here = st_.position();
  p.n = 2;
  p.leg[0] = here + overshoot_;
  p.leg[1] = p.target = here;
  return start(p);
}

MoveResult Focuser::probe(int32_t target, Source src) {
  if (!allowed(src)) return MoveResult::Refused;
  if (isMoving()) return MoveResult::Refused;
  if (target == st_.position()) return MoveResult::NoMove;
  Plan p;
  p.n = 1;
  p.leg[0] = p.target = target;
  if (src != Source::Internal) src_ = src;
  probing_ = true;
  MoveResult r = start(p);
  if (r != MoveResult::Started) probing_ = false;
  return r;
}

void Focuser::abortMove() {
  if (!isMoving()) return;
  pending_ = holding_ = settle_after_ = has_sub_ = false;
  st_.forceStop();
  unsettled_ = unsettled_ || leg_outward_;
  finish();
}

void Focuser::halt() {
  pending_ = false;
  has_sub_ = false;
  holding_ = false;
  settle_after_ = false;
  if (state_ == FState::Moving) { st_.stop(); state_ = FState::Stopping; }
}

bool Focuser::rezero(int32_t here) {
  if (isMoving()) return false;
  st_.setPosition(here);
  plan_ = Plan{};
  plan_.target = here;
  unsettled_ = false;  // set by hand at the stop
  return true;
}

void Focuser::setInhibit(uint8_t flag, bool on) {
  uint8_t before = inhibit_;
  inhibit_ = on ? (inhibit_ | flag) : (inhibit_ & ~flag);
  bool hard_now = inhibit_ & INH_HARD, hard_before = before & INH_HARD;
  if (hard_now && !hard_before && isMoving()) {
    pending_ = holding_ = settle_after_ = has_sub_ = false;
    st_.forceStop();
    unsettled_ = unsettled_ || leg_outward_;
    finish();
  }
}

void Focuser::finish() {
  st_.enable(false);  // hold current 0: the thread self-locks
  probing_ = false;
  if (slow_) { slow_ = false; st_.setSlow(false); }
  plan_.target = st_.position();
  state_ = FState::Idle;
}

bool Focuser::update() {
  if (!isMoving()) return false;
  if (st_.running()) return false;
  if (state_ == FState::Moving && has_sub_) {  // reached the zone boundary: finish this leg slowly
    has_sub_ = false;
    slow_ = true;
    st_.setSlow(true);
    st_.moveTo(sub_to_);
    return false;
  }
  if (state_ == FState::Moving && !holding_ && leg_ + 1 < plan_.n) {
    ++leg_;
    leg_outward_ = plan_.leg[leg_] > st_.position();
    driveTo(plan_.leg[leg_]);
    return false;
  }
  // Motion has ended (plan complete, limit reached, or stopped early).
  unsettled_ = leg_outward_;
  // An OUT hold that ran into the soft max settles too.
  bool was_pending = pending_, settle = settle_after_ || (holding_ && hold_dir_ > 0);
  int32_t pt = pending_target_;
  pending_ = holding_ = settle_after_ = false;
  finish();
  if (was_pending) moveTo(pt, Source::Internal);   // replan from the stopped position
  else if (settle) settleInward(Source::Internal);  // OUT hold released: end inward
  return !isMoving();
}
