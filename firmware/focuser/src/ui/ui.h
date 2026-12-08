// LVGL touch UI. Screens per docs/ui-design (Focus, Actions, Pad, Setup) + overlays.
#pragma once
#include <cstdint>

// Starts LVGL on the panel + GT911. Call after display_begin()/touch_begin().
void ui_begin();
// Runs LVGL timers and refreshes widgets from app.status(). Call every loop().
void ui_tick(uint32_t now_ms);
