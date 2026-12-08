#include "pod.h"
#include "config.h"

using namespace pod;

void Pod::reset() {
  fresh_ = true;
  raw_ = deb_ = ignore_ = stuck_ = 0;
  slew_key_ = focus_key_ = -1;
  slewing_ = holding_ = false;
  enc_acc_ = 0;
  push_long_ = false;
}

void Pod::lost(PodSink &out) {
  if (slewing_) out.podSlewStop();
  if (holding_) out.podHoldEnd();
  reset();
}

void Pod::stopAll(PodSink &out) {
  out.podStop();  // halts the focuser and aborts any pad slew
  slew_key_ = focus_key_ = -1;
  slewing_ = holding_ = false;
  push_long_ = false;
  ignore_ |= deb_;  // keys still held do nothing until released
}

void Pod::update(const PodSample &s, uint32_t now, PodSink &out) {
  const uint16_t pr = (uint16_t)(~s.gpio) & KEYS;
  if (fresh_) {  // first read after detect: whatever is held now is ignored until released
    raw_ = deb_ = ignore_ = pr;
    for (auto &t : change_ms_) t = now;
    for (auto &t : down_ms_) t = now;
    enc_prev_ = (uint8_t)((s.gpio >> ENC_A) & 3);
    fresh_ = false;
    return;
  }

  // Encoder: the latched state at the first change (if any), then the state now.
  if (s.intf & ENC) encFeed((uint8_t)((s.intcap >> ENC_A) & 3), out);
  encFeed((uint8_t)((s.gpio >> ENC_A) & 3), out);

  // Keys: a level must hold POD_DEBOUNCE_MS before it counts.
  for (uint8_t b = 0; b < 16; ++b) {
    const uint16_t m = pmask(b);
    if (!(KEYS & m)) continue;
    if ((pr ^ raw_) & m) { change_ms_[b] = now; raw_ ^= m; }
    if (((deb_ ^ raw_) & m) && now - change_ms_[b] >= cfg::POD_DEBOUNCE_MS) {
      deb_ ^= m;
      keyEdge(b, (deb_ & m) != 0, now, out);
    }
  }

  // Slew starts only after the key is held POD_SLEW_HOLD_MS (a glove brushing past doesn't nudge the mount).
  if (slew_key_ >= 0 && !slewing_ && now - down_ms_[slew_key_] >= cfg::POD_SLEW_HOLD_MS) {
    static const char dirs[4] = {'N', 'S', 'W', 'E'};
    out.podSlew(dirs[slew_key_]);
    slewing_ = true;
  }
  // Knob push held past POD_LONG_MS: the menu (once per push; the release then does nothing).
  if ((deb_ & pmask(PUSH)) && !(ignore_ & pmask(PUSH)) && !push_long_ && now - down_ms_[PUSH] >= cfg::POD_LONG_MS) {
    push_long_ = true;
    ++activity_;
    out.podKnobLong();
  }
  // Focus key held past POD_HOLD_MS: hold-to-drive (shorter = one step on release), as on the touch screen.
  if (focus_key_ >= 0 && !holding_ && now - down_ms_[focus_key_] >= cfg::POD_HOLD_MS) {
    out.podHoldStart(focus_key_ == OUT ? 1 : -1);
    holding_ = true;
  }
  // A key held past POD_MAX_PRESS_MS is treated as stuck (frozen or jammed switch): end its action, ignore it
  // until it lets go. The link heartbeat can't catch this: the link itself is fine.
  for (uint8_t b = 0; b < 16; ++b) {
    const uint16_t m = pmask(b);
    if (!(deb_ & m) || (ignore_ & m) || now - down_ms_[b] < cfg::POD_MAX_PRESS_MS) continue;
    stuck_ |= m;
    ignore_ |= m;
    if (b == slew_key_) {
      if (slewing_) out.podSlewStop();
      slew_key_ = -1;
      slewing_ = false;
    }
    if (b == focus_key_) {
      if (holding_) out.podHoldEnd();
      focus_key_ = -1;
      holding_ = false;
    }
  }
}

void Pod::keyEdge(uint8_t b, bool down, uint32_t now, PodSink &out) {
  const uint16_t m = pmask(b);
  ++activity_;
  if (!down) {
    const bool was_ignored = ignore_ & m;
    ignore_ &= (uint16_t)~m;
    stuck_ &= (uint16_t)~m;
    if (was_ignored) return;
    if (b == PUSH) {  // a short push (a long one already acted)
      if (push_long_) push_long_ = false;
      else if (menu_) out.podMenuClick();
      else if (!drive_) knob_focus_ = !knob_focus_;
      return;
    }
    if (b == slew_key_) {
      if (slewing_) out.podSlewStop();
      slew_key_ = -1;
      slewing_ = false;
    } else if (b == focus_key_) {
      if (holding_) out.podHoldEnd();
      else out.podJog(b == OUT ? 1 : -1);
      focus_key_ = -1;
      holding_ = false;
    }
    return;
  }
  down_ms_[b] = now;
  if (ignore_ & m) return;
  switch (b) {
    case STOP: stopAll(out); break;
    case N: case S: case W: case E:
      if (slew_key_ < 0) { slew_key_ = (int8_t)b; slewing_ = false; }  // a second direction is ignored
      break;
    case IN: case OUT:
      if (focus_key_ < 0) { focus_key_ = (int8_t)b; holding_ = false; }
      break;
    case PUSH: push_long_ = false; break;  // acts on release (short) or at POD_LONG_MS (long)
    default: break;
  }
}

// Quadrature: +1 / -1 per valid Gray-code step, 0 for no change or a skipped state (both bits flipped).
void Pod::encFeed(uint8_t ab, PodSink &out) {
  static const int8_t T[16] = {0, 1, -1, 0, -1, 0, 0, 1, 1, 0, 0, -1, 0, -1, 1, 0};
  if (ab == enc_prev_) return;
  enc_acc_ += T[(enc_prev_ << 2) | ab];
  enc_prev_ = ab;
  // Count at the rest position (both contacts open = 11). Half of a cycle is enough, so one missed edge at speed
  // still counts the detent; contact bounce cancels itself (+1 -1).
  const bool rest = ab == 3 || (cfg::POD_ENC_HALF_STEP && ab == 0);
  if (rest) {
    if (enc_acc_ >= 2) encDetent(1, out);
    else if (enc_acc_ <= -2) encDetent(-1, out);
    enc_acc_ = 0;
  }
}

void Pod::encDetent(int d, PodSink &out) {
  if (cfg::POD_ENC_INVERT) d = -d;
  enc_total_ += d;
  ++activity_;
  if (menu_) out.podMenuTurn(d);
  else if (drive_) out.podKnobFocus(d);
  else if (knob_focus_) out.podStepSize(d);
  else out.podRate(d);
}
