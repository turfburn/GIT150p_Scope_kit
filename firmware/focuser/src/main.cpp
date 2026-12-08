// ScopeFocuser firmware: JC4827W543 + TMC2209 + 17HS08 pancake on the Virtuoso GTi 150P focuser.
// Design: docs/design/firmware_design.md. Uncertain values: docs/design/uncertainty.md.
// One cooperative loop on core 1: net, focuser, battery, UI. Steps come from FastAccelStepper's hardware.
#include <Arduino.h>
#include "app.h"
#include "config.h"
#include "diag.h"
#include "hal_board.h"
#include "ui/ui.h"

void setup() {
  pinMode(pins::EN, OUTPUT);
  digitalWrite(pins::EN, HIGH);  // driver off before anything else (CLAUDE.md safety rule)
  log_begin();
  logf("\n[boot] ScopeFocuser %s\n", cfg::FW_VERSION);
  diag::begin();  // reset reason + what the last session was doing (shutdown hunt, 11-27)
  app.begin();
  if (!display_begin(app.settings().backlight_pct)) logf("[boot] display init failed\n");
  if (!touch_begin()) logf("[boot] GT911 not found\n");
  ui_begin();
}

void loop() {
  app.loop();
  ui_tick(millis());
  delay(1);
}
