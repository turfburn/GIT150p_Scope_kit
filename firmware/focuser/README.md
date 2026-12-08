# ScopeFocuser main firmware

Design: `docs/design/firmware_design.md`. Uncertain values and stubs: `docs/design/uncertainty.md`, with
the file:line index in `docs/design/breadcrumbs.md`. Connections: `docs/connections.md`.

## Layout
- `lib/core/`: pure C++ logic, tested on the laptop.
  - `config.h`: every tunable number.
  - `planner`: every move ends inward.
  - `focuser`: the state machine (holds, settle, inhibits).
  - `settings`: the NVS blob.
  - `battery`: warn level and mandatory cut-off.
  - `alpaca`: ASCOM Alpaca router and adapter.
  - `padproto`: pad-link lines.
- `src/`: ESP32-only glue.
  - `hal_board`: display, touch, backlight, ADC.
  - `hal_stepper`: TMC2209 + FastAccelStepper.
  - `hal_store`: NVS.
  - `net`: Wi-Fi AP, Alpaca HTTP + discovery, pad TCP.
  - `app`: the one API the UI uses.
  - `ui/`: the LVGL screens.
- `test/`: native tests (`run_native.py`, zig c++).
- `include/lv_conf.h`: LVGL 8.3 configuration.

## Commands (from the repo root)
```
python firmware/focuser/test/run_native.py         # unit + integration tests; also checks breadcrumbs
python -m unittest host/test_padlink_client.py host/test_contract.py
python -m platformio run -d firmware/focuser        # device build (safe any time)
python -m platformio run -d firmware/focuser -t upload --upload-port COMx   # FLASH: The author's go-ahead only
python -m platformio device monitor -d firmware/focuser -p COMx
```
`run_native.py` exits with code 2 and prints `BLOCKED` when Windows Application Control stops a freshly built
test exe. That's the environment, not a test failure: rerun.

## Correcting a value later
1. Find the ID in `docs/design/breadcrumbs.md`, e.g. U6 overshoot.
2. Physical tunables (overshoot, run current, battery calibration) are runtime settings. Change them on the Setup screen; no reflash.
   Constants (direction, limits, re-zero value, speeds) live in `lib/core/config.h`.
3. Update the row in `uncertainty.md`, rerun the tests, and add a line to `docs/HISTORY.md`.

## First boot on the board (after Phases 1 and 2 pass)
1. Battery off, motor connected, then battery on. Flash with the author's go-ahead.
2. The re-zero prompt appears. Turn the knob to the bottom stop and choose RE-ZERO (position −0.500 mm).
3. Join Wi-Fi `ScopeFocuser` (password in Setup; default STANDIN `focus1234`). Open
   `http://192.168.4.1/management/v1/configureddevices` in a browser: it should list the focuser.
4. Focus screen: tap OUT 50 µm. The drawtube should move out and then back in, ending inward. If it moves in first, flip
   `DIR_HIGH_IS_OUTWARD` (U10).
