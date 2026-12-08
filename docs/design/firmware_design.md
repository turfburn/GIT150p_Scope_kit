# Focuser system design (v0.1, 2026-11-17)

This is the build plan for the full system. Anything uncertain is tagged in code and listed in
`docs/design/uncertainty.md`, so it can be corrected later in one place (see "Correction workflow").

## 1. Scope
- **Firmware:** the handheld box (JC4827W543 + TMC2209 + 17HS08 pancake).
  - Motor focus with every move ending inward.
  - Touch UI with four screens.
  - Battery monitoring and cut-off.
  - Settings and position saved to NVS.
  - ASCOM Alpaca focuser over Wi-Fi.
  - Pad link to the laptop over Wi-Fi.
- **Host (laptop):** `host/padlink_client.py`, a CenterBox input module, drop-in beside `inputs.py`.
  - Connects to the box's pad port and turns its messages into `box.submit("move"/"stop", ...)`.
  - Stops the mount if `hb` stops for 500 ms.
  - SharpCap talks to the focuser directly over Alpaca; nothing on the host is needed for that.
- **Not in scope yet:**
  - Temperature: DS18B20 placeholder only.
  - Autofocus trigger (U19): stub message only.
  - CyberBrick remote.
  - OTA.

## 2. Layout
```
firmware/focuser/
  platformio.ini         env "board" (ESP32-S3 N4R8, huge_app, OPI PSRAM); build dir outside cloud-synced folders
  lib/core/              PURE C++17, no Arduino: unit-tested on the laptop
    config.h             every tunable constant, each tagged STANDIN/UNCERTAIN where unknown
    units.h              µstep <-> µm <-> mm
    planner.*            target -> list of legs; enforces "final leg inward" + soft limits
    focuser.*            state machine over an IStepper interface; position, halt, faults
    settings.*           Settings struct, defaults, validation, versioned blob (de)serialise
    battery.*            ADC mV -> pack V (calibration), filter, warn / cut-off with hysteresis
    alpaca.*             Alpaca Focuser v3 + management API router: (method, path, params) -> HTTP status + JSON
    padproto.*           pad-link line protocol encode/decode, hb scheduler
  src/                   Arduino/ESP32 only (thin, not unit-tested; covered by bench tests)
    main.cpp             wiring, single cooperative loop
    hal_stepper.*        TMC2209 UART config + FastAccelStepper step generation, implements IStepper
    hal_store.*          NVS (Preferences) for settings + position
    hal_board.*          display (Arduino_GFX NV3041A), GT911 touch, backlight, battery ADC (from bringup)
    net.*                Wi-Fi AP/STA, Alpaca HTTP server + UDP discovery, pad TCP server
    ui/*                 LVGL screens: status bar, Focus, Actions, Pad, Setup, overlays
  test/                  native tests (tests/run_native.py, zig c++)
host/
  padlink_client.py      CenterBox input module; test_padlink_client.py
tools/
  breadcrumbs.py         scans tags -> docs/design/breadcrumbs.md; fails on unregistered IDs
```

## 3. Core rules and numbers (source in brackets)
| Item | Value | Status |
|---|---|---|
| Lead | 2.0 mm/turn nut, z72 ring, z38 pinion → 1.0556 mm per motor turn [CLAUDE.md] | given |
| µsteps | 16 → 3200 µsteps/turn → **0.32986 µm/µstep** (CLAUDE.md rounds this to ≈ 0.33) | U11 microstep setting |
| Position unit | int32 µsteps, **increasing outward** | U10 (DIR level) |
| Alpaca step | 1 µstep; StepSize 0.33 µm; MaxStep = soft max | UNCERTAIN: SharpCap AF step granularity |
| Soft limits | 0.0 … 8.0 mm | U12 STANDIN |
| Re-zero | at the bottom stop, set position = −0.50 mm | C3 STANDIN |
| Overshoot | 150 µm (must exceed the 0.12 mm thread slop) | U6 STANDIN |
| Run current | 300 mA RMS, clamp 100–700, hold 0, driver off between moves | U4 STANDIN |
| Speed / accel | 2 rev/s max, 8 rev/s² | STANDIN |
| Battery | V = mV × 133/33 × gain + offset (gain 1, offset 0); warn 6.6 V; cut-off 6.0 V for 5 s | U7, U8 STANDIN |
| Jog steps | 5 / 50 / 500 µm [UI design] | given |

**Every final approach is inward.**
- Inward target: a single leg.
- Outward target: one leg out to target + overshoot, then one leg back in to the target.
- If target + overshoot would exceed the soft max, the overshoot leg is clamped to the soft max. If the inward leg is then shorter than the overshoot, the plan carries a `short_takeup` warning.
- OUT jogs, presets, the pad, Alpaca `Move()` and Last Good Focus all go through the same planner.
- Alpaca `IsMoving` stays true until the last leg finishes. SharpCap's own backlash compensation must be 0.

**Driver EN:** high at boot, between moves, on halt, on fault and on cut-off. Moves are refused if the TMC2209 UART link fails its version check (0x21).

## 4. Runtime model
- One cooperative `loop()` on core 1:
  - `ui.tick()` (LVGL)
  - `focuser.update(now)`
  - `net.poll()` (HTTP, UDP, pad TCP)
  - `battery.update()` every 250 ms
  - position saves
- Every command source (UI, Alpaca, pad) calls the `Focuser` API from this one thread, so no locks are needed.
- FastAccelStepper generates steps in hardware. `IStepper` exposes `moveTo(abs)`, `isRunning()`, `stop()`, `position()`, `enable(bool)`.
- Position is saved to NVS when a move ends (not during it) and on re-zero. Settings are saved on change.
- **Boot:**
  - EN high.
  - Load settings and position.
  - Start the display.
  - Show the **re-zero prompt** ("Position from last session: X mm. Knob used? Re-zero / Keep"). The box can't tell whether the hand knob was used.
  - Then start Wi-Fi.

## 5. Network
- **Wi-Fi:** the box hosts an AP (SSID `ScopeFocuser`, WPA2, password in settings; defaults are STANDIN). If a station SSID is configured, it tries that first for 10 s.
- **Alpaca (port 80):**
  - Device: `/api/v1/focuser/0/...`, Focuser interface v3.
  - Supported: Absolute = true, IsMoving, MaxIncrement, MaxStep, Position, StepSize, TempComp = false, TempCompAvailable = false, Temperature (NotImplemented until DS18B20), Halt, Move.
  - Common members: Connected, Description, DriverInfo, DriverVersion, InterfaceVersion = 3, Name, SupportedActions = [].
  - Management: `/management/apiversions`, `/management/v1/description`, `/management/v1/configureddevices`.
  - Discovery: UDP 32227, `alpacadiscovery1` → `{"AlpacaPort":80}`.
  - Errors use the Alpaca codes: 0x400 not implemented, 0x401 invalid value, 0x407 not connected, 0x40B invalid operation, 0x500 driver error.
  - Behaviour: case-insensitive parameter names, ClientTransactionID echoed, ServerTransactionID incremented.
- **Pad link (TCP 4031, STANDIN):** the box is the server and CenterBox's `padlink_client` connects. Lines are newline-terminated ASCII (doc 10).
  - **Box → host:**
    - `hello focuser <ver>`
    - `move N|S|E|W` on press, `stop` on release
    - `rate+` / `rate-`
    - `hb` every 200 ms while a direction is held
    - `af` (autofocus request; U19 stub)
  - **Host → box:**
    - `RATE n` (shown on the Pad screen)
    - `MOUNT ok|none`
    - `MSG <text>` (status line)
  - **Host failsafe:** no `hb` for 500 ms while moving, or a dropped socket → `stop`.
  - **UNCERTAIN:** the mapping of N/S/E/W to alt-az axes and their signs, and the 4 rate steps from `AxisRates`. Both are owned by the host and configurable there.

## 6. UI (from `docs/ui-design/`)
- **Status bar (every screen):** state text, link dot (Wi-Fi client / pad host connected), battery V and %, temperature "--".
- **Focus:**
  - Big position readout in mm (3 decimals) and steps.
  - IN and OUT jog buttons; OUT reads "ends inward".
  - Step selector 5 / 50 / 500 µm.
  - Camera and Visual preset buttons (long-press to store).
  - STOP.
- **Actions:**
  - Run Autofocus (sends `af`; disabled with a note while U19 is open).
  - Save Last Good Focus / Go to it (position only, no clock).
  - Go to Camera / Visual.
- **Pad:** N/S/E/W hold-to-move, rate − / +, rate shown, STOP. It's disabled with "no laptop" while the pad host isn't connected.
- **Setup:**
  - Brightness (12 % default)
  - Overshoot µm
  - Run current mA
  - Re-zero at the bottom stop
  - Touch lock
  - Wi-Fi info (SSID, IP)
- **Overlays:**
  - Boot re-zero prompt
  - Low battery (warn banner; cut-off is a full-screen lock)
  - Driver fault (with its text)
  - Move refused (limit / no driver)
- **Gaps from the UI notes** (absolute position entry, microstep setting): stubbed and listed in the register.
- Night palette: red on black (#FF2410 / #3D0500), no white anywhere.

## 7. Testing
- **Unit tests (native, laptop):** `python firmware/focuser/test/run_native.py`. It compiles `lib/core` and each `test/test_*.cpp` with `zig c++` and runs them. One test file per core module.
- **Integration (native):** `test_integration.cpp` drives the Alpaca router → Focuser → Planner → a fake stepper (an instant or timed simulator) end to end. It covers the inward-approach rule as SharpCap would see it (Move, poll IsMoving, read Position), plus halt, limits and cut-off.
- **Host:** `python -m unittest host/test_padlink_client.py`. A fake CenterBox `box` plus a fake box TCP server, to test the hb watchdog and the stop on disconnect.
- **Device build:** `python -m platformio run -d firmware/focuser` must succeed, with flash use reported (N1).
- **Bench and sky tests:** The author's, per the runbook. Each phase ends with one.

## 8. Correction workflow (low overhead now, accurate fixes later)
- **Tags in code:**
  - `STANDIN(Uxx): <value and why>` marks a placeholder number. All of them live in `config.h` or `Settings` defaults.
  - `UNCERTAIN(Uxx): <assumption>` marks an assumption about behaviour.
  - `STUB(Uxx): <what's missing>` marks something not built.
  - `Uxx` IDs reuse the STATUS.md U-numbers. New ones are `D1…` (design) in `uncertainty.md`.
- `tools/breadcrumbs.py` writes `docs/design/breadcrumbs.md`, an ID → file:line index. It fails if a tag uses an ID that isn't in the register, so nothing gets lost. The test runner calls it.
- **When a measurement arrives:**
  1. Look up the ID in `breadcrumbs.md`.
  2. Change the value (usually in `config.h`).
  3. Update the register.
  4. Rerun the tests.
- **Physical settings** (current, overshoot, calibration, limits) are runtime `Settings` saved to NVS and editable from Setup. Most corrections need no reflash.
- `docs/HISTORY.md` is the build history: one dated line per step, with test results.

## 9. Changes from the validation pass (2026-11-17, Sonnet review)
1. **Pad release vs stop (CenterBox interface).**
   - The box sends `stop` when the arrow is released. The client turns that into `submit("move", axis=k, rate=0.0)` for both axes, without an abort.
   - The STOP key sends `abort` → `submit("stop")`. The hb watchdog and a dropped socket also send `submit("stop")`.
   - `rate` is signed deg/s, passed straight to ASCOM `MoveAxis`. Axis 0 = primary (az), 1 = secondary (alt).
   - Delivered as a thread class like `SerialButtons`. Registering it in CenterBox start-up is a manual step (`host/README.md`).
2. **Hold-to-drive.**
   - Holding IN runs one continuous leg toward the soft min; releasing stops it, and the move has already ended inward.
   - Holding OUT runs one continuous leg toward the soft max. On release it stops, then **settles**: out by the overshoot, back in to the stopped position.
   - A tap is still one planned step.
3. **"Unsettled" flag.** Set when motion ends on an outward leg: a halt mid-overshoot, an OUT hold, or a fault mid-leg. Shown on the status bar. **SETTLE INWARD** (Actions screen) and every planned move clear it.
4. **Re-zero.**
   - Done by hand: the driver stays off, the knob turns to the bottom stop, then Set. The motor never drives into the stop.
   - The internal position may sit below the soft min (−0.50 mm).
   - Alpaca publishes `Position = internal − REZERO_AT` (so 0 = the bottom stop, never negative) and `MaxStep = SOFT_MAX − REZERO_AT`. Tagged C3.
5. **Boot prompt lock.** `INH_BOOT` refuses every move (UI, Alpaca, pad) until Re-zero or Keep is chosen.
6. **Pins.** IO46 (strapping) and IO5 (on-board BAT divider) are listed as never-use in `hal_board.h`.
   - Motor hot-plug warning on the Setup screen and in the bench docs. Firmware can't enforce it.
7. **Cut-off (U8, D14).**
   - Checked only while idle; motor load would sag the reading and trip it falsely.
   - During a move there is a hard floor of 5.6 V (STANDIN D14).
   - Once tripped it latches until power-off (a pack swap means a reboot). It stops Alpaca and pad moves too.
   - Warn has hysteresis.
   - IO9 is ADC1, so it works alongside Wi-Fi.
8. **Driver faults.**
   - `DRV_STATUS` is polled every 100 ms while moving and after each move: ot, otpw, s2ga/b, s2vsa/b, uv_cp.
   - A failed version read means no UART link or no VM. Either one refuses moves.
9. **UI.**
   - Pad screen gets the ALT-AZ ⇄ FOCUS mode toggle. In focus mode, UP/DOWN = OUT/IN and LEFT/RIGHT = step size; the centre key is STOP.
   - The link label reads `WI-FI · ASCOM`.
10. **Alpaca details.**
    - Errors are HTTP 200 with `ErrorNumber`/`ErrorMessage`. HTTP 400 only for malformed requests.
    - Setters: `PUT connected` and `PUT tempcomp`. `true` with TempCompAvailable = false → 0x400.
    - `configureddevices`: DeviceName / DeviceType "Focuser" / DeviceNumber / UniqueID.
    - `description`: ServerName / Manufacturer / ManufacturerVersion / Location.
    - `apiversions` = [1]. Discovery replies unicast to the sender.
    - InterfaceVersion **3** (IFocuserV3), which every client accepts. Whether SharpCap 4.1 sees Alpaca directly or through ASCOM dynamic clients is D13.
11. **Gear ratio.** 2.0 × 38/72 = 1.0556 mm/turn → 0.32986 µm/µstep. CLAUDE.md/STATUS say 1.053 (0.3291). The code derives the value from tooth counts. The docs are flagged for the author, not edited silently.
12. **Kept, but tiny:** `breadcrumbs.py` (one regex, about 40 lines) and `padproto` (line parsing only). No timed simulator: the integration test uses an instant fake stepper with a step-per-update mode.
13. **D11 fallback:** if FastAccelStepper fails on core 3.x, use AccelStepper (allowed) driven from a 50 µs esp_timer. Don't build both.

## 10. Geometry settings, soft approach, end detection (2026-11-17, the author)
- **Runtime settings** (Setup screen, NVS, sanitised): mm per motor turn (C12), bottom/top stop, soft min/max, approach zone (mm), approach current (mA), StallGuard threshold.
  - Positions stay in µsteps, so a corrected scale or stop doesn't lose the position. Re-zero after changing either.
  - Sanitise enforces: stop_bottom + 0.2 ≤ soft_min < soft_max − 1 mm, and soft_max + overshoot + 0.2 ≤ stop_top.
- **Soft approach (D17):** any leg heading toward a soft limit and ending inside the approach zone (default 0.5 mm) is split.
  - It runs fast to the zone boundary, then the rest at 0.25 rev/s and at the approach current. Lower current means lower torque: a capped push.
  - The overshoot excursion above the soft max is slow too. Moves away from an end stay fast.
- **End detection: there is no end sensor.** The ends are protected by, in order:
  1. Counted position plus soft limits. They hold as long as the count is right; it goes wrong if the hand knob was used, steps were skipped, or the box lost power mid-move. Hence the boot re-zero prompt.
  2. The approach zone: if the count is wrong, the motor meets the stop slowly, at reduced torque.
  3. The current limit itself: the TMC2209 regulates coil current, so motor torque can't exceed what the run or approach current gives. Doc 14 puts the nut torque at about 30 N·cm at 1 A.
     - Scaling roughly with current gives about 21 N·cm at the 700 mA ceiling and about 9 N·cm at 300 mA.
     - Through the 2 mm thread that is very roughly 20–45 N of axial push at 700 mA, depending on friction. That's an estimate from doc 14's numbers, not a measurement.
     - The risk this leaves is the thread wedging at a stop (it self-locks), more than parts breaking.
  4. **StallGuard4 (D18), log only for now.** SG_RESULT is logged every 100 ms during moves (`[sg] …` on serial) and `tmc_bench` prints min/avg/max per move.
     - A stall stop (halt + "STALL – re-zero" chip) exists but is off (`stall_sg` = 0) until the bench shows SG_RESULT separates "free" from "pushing a stop" at both speeds.
     - StallGuard is weak at low speed, so the zone speed may need to rise for it to work.
  - **Not available:** a true current or load measurement. The TMC2209 regulates current; it doesn't report it, and SG_RESULT is its only load indicator.

## 11. Autofocus triggers and the target list (2026-11-17, the author: SharpCap Pro confirmed)
- **Box → host additions:** `af` (SharpCap autofocus), `afb` (Bahtinov), `targets` (request the list), `goto <id>`.
- **Host → box additions:** `TGT <id>|<name>|<type>|<mag>|<alt>` per target, then `TGTEND <n>`. Status keeps using `MSG <text>`.
- **Autofocus (U19 → D19, D20):**
  - CenterBox's pad client passes `af` / `afb` to a small **SharpCap-side bridge**: an IronPython 2.7 startup script inside SharpCap, listening on 127.0.0.1.
  - That bridge calls SharpCap's scripting API. The method names are unverified (D19): check them in SharpCap's script console with autocomplete.
  - Whether SharpCap can move the focuser from a Bahtinov reading is unknown (D20). The fallback is to open SharpCap's Bahtinov tool and focus with the handheld's jog keys.
  - SharpCap's own backlash compensation stays 0; the box ends every move inward.
- **Targets (D21, D22):**
  - The list lives on the laptop, read from the author's existing `astro-kit/ladder_targets.csv` (Stellarium list format: pipe-separated, RA in hours, Dec in degrees).
  - The box has no clock, so the host works out the current altitude (site from the mount's ASCOM SiteLatitude/SiteLongitude, else config) and sends targets above a minimum altitude, highest first. At most 120 are sent.
  - The **Targets** screen on the box shows name, type, altitude and magnitude, filtered by type. GOTO sends `goto <id>`.
  - CenterBox runs its existing `goto` (slew + plate-solve recentre). Through CenterBox rather than SharpCap, because CenterBox already owns GoTo and centring.
