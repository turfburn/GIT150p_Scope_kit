// NVS persistence: one settings blob + the position. Bad/missing blob -> defaults.
#pragma once
#include <cstdint>
#include "settings.h"

namespace store {
void begin();
Settings loadSettings();          // validated + sanitised
void saveSettings(Settings &s);   // seals (CRC) then writes
// Position is written when a move ends and on re-zero (NVS wear-levels; a few writes per minute is fine).
// trusted = the move that left it there ended normally. markMoving() clears it when a move starts, so a power
// loss, brown-out or fault mid-move leaves it false and the next boot asks for a re-zero (no KEEP).
bool loadPosition(int32_t &pos, bool &trusted);
void savePosition(int32_t pos, bool trusted);
void markMoving();
}  // namespace store
