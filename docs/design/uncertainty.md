# Uncertainty register

Every `STANDIN(id)`, `UNCERTAIN(id)` or `STUB(id)` tag in the code must use an ID listed here.
`tools/breadcrumbs.py` enforces that and writes the file:line index to `breadcrumbs.md`.
The U-numbers are the same as in `docs/STATUS.md`.

| ID | Topic | Current assumption | Resolve by |
|---|---|---|---|
| U4 | Run current | 300 mA RMS start, 100–700 clamp | Bench spin + on-scope drag (tmc_bench) |
| U6 | Lost motion → overshoot | 150 µm (> 0.12 mm thread slop) | Backlash measurement on the scope |
| U7 | Battery ADC calibration | gain 1.0, offset 0 on mV × 133/33 | 3–4 meter vs reading pairs |
| U8 | Low-battery cut-off | 6.0 V held for 5 s; warn 6.6 V | The author's choice + pack spec |
| U10 | Direction sign | DIR high = outward; position grows outward | First motor-on-scope test |
| U11 | Microsteps | 16 | Bench; keep unless resolution or noise argues otherwise |
| U12 | Soft limits | 0.0 … 8.0 mm | Measure the travel on the scope |
| U17 | Preset positions | none stored; the user sets them on the scope | First focus night |
| U19 | Autofocus trigger | box `af`/`afb` → CenterBox → SharpCap-side bridge script (see D19/D20) | First AF run |
| C3 | Re-zero reference | bottom stop = −0.50 mm | The author confirms |
| D1 | Speed / accel | 2 rev/s, 8 rev/s² | Bench (stall-free) + on-scope |
| D2 | Alpaca step size | 1 step = 1 full step = 16 µsteps (5.28 µm) since 2026-11-19 (was 1 µstep) | SharpCap AF run (step granularity it likes) |
| D3 | Wi-Fi defaults | AP SSID `ScopeFocuser`, pass `focus1234`, AP IP 192.168.4.1 | The author sets the real password |
| D4 | Pad link port / format | TCP 4031, ASCII lines (doc 10) | Host integration test with CenterBox |
| D5 | Pad direction mapping | N/S = alt ±, E/W = az ±, signs host-side | First pad night |
| D6 | LVGL version and display path | LVGL 8.3 + Arduino_GFX partial flush direct to panel. Board facts (11-17): IPS false = right colours with GFX 1.6.9, rotation 2 = factory orientation, GT911 needs no flip; the early 'freeze' was the USB log stall, not the panel. **Verified 11-17:** main firmware UI draws and all five pages respond to touch with the direct partial flush | Resolved (soak still to do) |
| D7 | Flash budget (N1) | LVGL + Wi-Fi + Alpaca fit the 3 MB app slot | Build size report |
| D8 | Knob-session detection | can't detect; boot prompt to re-zero | none (by design) |
| D9 | Temperature | ESP32-S3 die sensor (`temperatureRead()`), reads above ambient; status bar + Moonlite `:GT#` (the author 11-30: close enough). Alpaca Temperature still NotImplemented | pod I²C sensor (TMP117/SHT40) if it matters |
| D10 | Absolute position entry, microstep setting UI | stubbed | UI follow-up |
| D11 | FastAccelStepper on Arduino core 3.x / S3 | assumed to work | First on-device build and run |
| D12 | TMC2209 sense resistor | 0.11 Ω (BTT spec) | Read the R on the board |
| D13 | SharpCap + Alpaca path | SharpCap 4.1 finds the Alpaca focuser (directly, or through ASCOM dynamic clients) | First laptop connection |
| D14 | Cut-off under load | 5.6 V hard floor while moving; 6.4 V/5 s cut-off only checked when idle (was 6.0 until 2026-11-19); deep sleep 8 s after cut-off | Bench: pack sag during moves; meter the display brown-out voltage with the adjustable buck |
| D15 | Battery % curve | linear 6.4–8.4 V | Pack discharge data |
| D16 | Driver fault polling | DRV_STATUS every 100 ms while moving | Bench (does the UART traffic disturb stepping?) |
| C12 | mm per motor turn | 1.05556 (2.0 × 38/72); the docs say 1.053. **Runtime setting** (Setup) | Measure a long move with calipers (e.g. 8 mm commanded) |
| D17 | Approach zone near the ends | 0.5 mm inside each soft limit at 0.25 rev/s; approach current = run current until the drag test | Drag test + bench: the lowest current that still moves the drawtube reliably |
| D18 | Stall / end detection | Auto-zero (UI RE-ZERO / serial `az`): seek inward until SG_RESULT < 60 % of baseline for 3 samples (0.5 rev/s, 250 mA), then 2 confirm touches; zero = their mean if they span <= 150 um (11-22, the author: "good enough" to place the soft limits, not focus-grade). Absolute `stall_sg` stop still off | Watch for false confirms on the scope; tighten only if limits land wrong |
| D19 | SharpCap scripting call for autofocus | IronPython bridge inside SharpCap calls its AF routine; exact API name unverified | SharpCap script console autocomplete (`SharpCap.`) |
| D20 | Bahtinov-driven focusing in SharpCap | unknown whether SharpCap can move the focuser from a Bahtinov reading; fallback = open the Bahtinov tool, jog by hand | SharpCap 4.1 docs / try it |
| D21 | Target catalogue | `astro-kit/ladder_targets.csv` (78 targets); max 120 sent to the box | The author's lists |
| D22 | Site for altitude | mount's ASCOM SiteLatitude/Longitude, else `padlink.site` in config; min altitude 15° | First night: compare with Stellarium |
| D23 | Hold-to-move backstops | touch counts as released after 200 ms with no fresh GT911 report; pad slews end after 30 s held | Bench: a still finger on hold-IN for 10 s keeps moving (else raise TOUCH_STALE_MS) |
| D24 | SharpCap lockout | box focus moves refused while an Alpaca client moves the focuser and for 5 s after; STOP always works | First SharpCap AF run: is 5 s enough between AF steps? |
| D25 | Jam limit in normal running | trips below 25 % of the cruise baseline for 3 samples (0.3 s), cruise speed only, not in the approach zone or a probe; forceStop + STALL | Bench + first nights: no false trips on long moves (cold, camera load) |

| D26 | Button pod key timings | debounce 10 ms, slew after 50 ms held, focus hold-to-drive after 400 ms, knob push held 2.5 s = menu, stuck key cut off at 30 s | Bench with the pod: gloved presses, no nudges from brushes |
| D27 | Pod encoder type | EC11, one quadrature cycle per detent, rest = both contacts open; direction not set | Bench: one count per click, and the direction feels right |
| D28 | Pod screen timeouts | hand-control screen closes 10 s after the last pod input; knob menu closes after 30 s idle; knob FOCUS clicks sent after the knob rests 150 ms | First night: long enough to read, not in the way |
