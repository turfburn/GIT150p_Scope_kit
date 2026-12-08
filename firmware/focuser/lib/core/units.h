// Position units. Internal unit: int32 microsteps, growing outward. The mm scale is runtime
// (Settings::mm_per_turn): stored positions stay in µsteps, so changing the scale only changes mm readouts
// and how mm settings (limits, presets entered in mm) map onto steps.
#pragma once
#include <cmath>
#include <cstdint>
#include "config.h"

namespace units {
inline double &um_per_ustep() {
  static double v = cfg::MM_PER_TURN_DEFAULT * 1000.0 / cfg::USTEPS_PER_TURN;
  return v;
}
inline void set_mm_per_turn(double mm) { um_per_ustep() = mm * 1000.0 / cfg::USTEPS_PER_TURN; }
inline int32_t um_to_usteps(double um) { return (int32_t)std::lround(um / um_per_ustep()); }
inline int32_t mm_to_usteps(double mm) { return um_to_usteps(mm * 1000.0); }
inline double usteps_to_um(int32_t s) { return s * um_per_ustep(); }
inline double usteps_to_mm(int32_t s) { return s * um_per_ustep() / 1000.0; }
}  // namespace units
