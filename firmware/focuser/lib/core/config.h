// Single home for every tunable constant. Pure C++, no Arduino.
// Tags: STANDIN(id) = placeholder number; UNCERTAIN(id) = assumed behaviour; STUB(id) = not built.
// IDs are listed in docs/design/uncertainty.md; tools/breadcrumbs.py indexes them.
#pragma once
#include <cstdint>

namespace cfg {

// ---- Mechanics (CLAUDE.md: nut 2.0 mm/turn, ring z72, pinion z38, direct drive) ----
constexpr double NUT_MM_PER_TURN = 2.0;
constexpr int RING_TEETH = 72;
constexpr int PINION_TEETH = 38;
// Default only: the live value is Settings::mm_per_turn (Setup screen), so a measured lead needs no reflash.
// UNCERTAIN(C12): 2.0 x 38/72 = 1.05556 from tooth counts; CLAUDE.md/STATUS say 1.053. Measure over a long move.
constexpr double MM_PER_TURN_DEFAULT = NUT_MM_PER_TURN * PINION_TEETH / RING_TEETH;  // 1.05556
constexpr double MM_PER_TURN_MIN = 0.5, MM_PER_TURN_MAX = 3.0;
constexpr int FULL_STEPS_PER_TURN = 200;  // 1.8 deg 17HS08-1004S
// STANDIN(U11): 16 microsteps (CLAUDE.md). Changing it rescales every stored position: keep it fixed.
constexpr int MICROSTEPS = 16;
constexpr int USTEPS_PER_TURN = FULL_STEPS_PER_TURN * MICROSTEPS;              // 3200
// Alpaca step = 1 full step (5.28 um at the drawtube; CFZ is about +-6.5 full steps). Finer is false precision:
// the driver is off between moves (hold current 0), so the rotor can relax by up to half a full step anyway.
constexpr int ALPACA_USTEPS_PER_STEP = MICROSTEPS;

// ---- Direction ----
// UNCERTAIN(U10): DIR pin HIGH moves the drawtube OUTWARD. Position counts grow outward
// (ASCOM convention). If the first on-scope test shows the opposite, flip this one flag.
constexpr bool DIR_HIGH_IS_OUTWARD = true;

// ---- Travel (defaults; live values are in Settings, editable on the Setup screen) ----
// STANDIN(C3): mechanical stops on the CAD scale (0 = drawtube fully in): bottom -0.50, overtravel tab 16.60
// (focuser v2.7b, 2026-11-18: travel +7 mm, taller pinion + arm; was 9.60).
// Re-zero (knob at the bottom stop) sets position = STOP_BOTTOM.
constexpr double STOP_BOTTOM_MM_DEFAULT = -0.50;
constexpr double STOP_TOP_MM_DEFAULT = 16.60;
// STANDIN(U12): soft limits 0.0 .. 15.0 mm (v2.7b; was 8.0). Must sit inside the stops (Settings sanitize enforces the gaps below).
constexpr double SOFT_MIN_MM_DEFAULT = 0.0;
constexpr double SOFT_MAX_MM_DEFAULT = 15.0;
constexpr double LIMIT_GAP_MIN_MM = 0.20;   // soft limit to stop, minimum; soft max also leaves room for the overshoot
// STANDIN(D17): approach zone near each soft limit: slow and at reduced current, so a wrong position count
// (knob used, skipped steps) meets a stop gently. Approach current default = run current until the drag test (U4).
constexpr double APPROACH_MM_DEFAULT = 0.50;
constexpr uint32_t APPROACH_USTEPS_S_DEFAULT = USTEPS_PER_TURN / 4;  // 0.25 rev/s, about 0.26 mm/s

// ---- Motion ----
// STANDIN(U6): overshoot for the inward final approach. Must exceed the 0.12 mm thread slop.
constexpr double OVERSHOOT_UM_DEFAULT = 150.0;
constexpr double OVERSHOOT_UM_MIN = 130.0, OVERSHOOT_UM_MAX = 1000.0;
// STANDIN(D1): cruise 2 motor rev/s (about 2.1 mm/s at the drawtube), reached only after a 1 s ramp.
// 11-18 (the author, bench): the old 8 rev/s^2 hit full speed in 0.25 s, so jogs and the inward finish snapped.
// Accel 2 rev/s^2: full speed needs 1 rev (1.06 mm) of ramp at each end, so any move under ~2.1 mm never
// reaches cruise. Approximate times: 50 um 0.3 s, 150 um finish 0.55 s, 500 um 1.0 s.
constexpr uint32_t MAX_SPEED_USTEPS_S = 2 * USTEPS_PER_TURN;
constexpr uint32_t ACCEL_USTEPS_S2 = 2 * USTEPS_PER_TURN;
// STANDIN(D1): hold-to-drive cruise (touch and pod IN/OUT held). 11-22 (the author, on the scope): the full 2 rev/s
// was a little fast to stop on target; 1.25 rev/s is about 1.3 mm/s at the drawtube.
constexpr uint32_t HOLD_SPEED_USTEPS_S = USTEPS_PER_TURN * 5 / 4;
// Soft start/stop: acceleration itself ramps up from 0 over the first 160 usteps (about 50 um), so the move
// doesn't jerk off the line (FastAccelStepper setLinearAcceleration).
constexpr uint32_t ACCEL_SOFT_USTEPS = 160;
// Jog step choices on the Focus screen (UI design).
constexpr double JOG_STEPS_UM[3] = {5.0, 50.0, 500.0};

// ---- Driver (TMC2209, BTT V1.3) ----
// STANDIN(U4): run current start 300 mA RMS (30 % of the 1.0 A rating); never above 700.
constexpr uint16_t RUN_MA_DEFAULT = 300, RUN_MA_MIN = 100, RUN_MA_MAX = 700;
// STANDIN(D12): sense resistor 0.11 ohm per the BTT spec; read the R on the board.
constexpr float R_SENSE_OHM = 0.11f;
constexpr uint8_t TMC_ADDR = 0;            // MS1/MS2 to GND
constexpr uint8_t TMC_VERSION = 0x21;      // IOIN version; anything else = no UART link

// ---- Battery (2S pack via 100k/33k into IO9) ----
constexpr double DIVIDER_RATIO = 133.0 / 33.0;
// STANDIN(U7): ADC calibration, identity until meter pairs arrive.
constexpr double BATT_GAIN_DEFAULT = 1.0, BATT_OFFSET_V_DEFAULT = 0.0;
// STANDIN(U8): cut-off 6.4 V (3.2 V/cell) held for 5 s, warn 6.8 V (2026-11-19 review: the display browns out
// at ~6.3-6.5 V pack with the fixed buck (U13), so the old 6.0 V cut-off was never reached). Mandatory: no
// protection board confirmed (U9). At cut-off the box saves, then deep-sleeps (BATT_SLEEP_DELAY_MS later).
constexpr double BATT_WARN_V = 6.8;
constexpr double BATT_CUTOFF_V = 6.4;
constexpr uint32_t BATT_CUTOFF_HOLD_MS = 5000;
constexpr double BATT_HYST_V = 0.15;
constexpr double BATT_FULL_V = 8.4, BATT_EMPTY_V = 6.4;  // for the % shown (linear, rough)
// STANDIN(U8): time the cut-off screen shows before the box deep-sleeps (backlight, Wi-Fi, CPU off).
constexpr uint32_t BATT_SLEEP_DELAY_MS = 8000;
// Below this the divider is treated as not connected (USB-only bench power): no cut-off, shown as "--".
// 4.0, was 1.0 (11-22): with the pack switched off and USB in, the sense reads ~1.4 V (5 V leaking back through D1
// and the buck onto the pack side). That read as a dead pack: cut-off and deep sleep on the bench. A 2S pack never
// rests below ~5 V, so anything under 4 V is "no pack".
constexpr double BATT_ABSENT_V = 4.0;
// If the driver answers (so VM, so the pack, is there) but the divider reads Absent this long, the sense wire
// is broken: refuse moves (INH_BATT_SENSE), because the mandatory cut-off can't see the pack.
constexpr uint32_t BATT_SENSE_LOST_MS = 2000;

// ---- Hold-to-move safety ----
// STANDIN(D23): a touch counts as released if the GT911 has sent no fresh report for this long. Catches a lost
// release report (one failed I2C read), which would otherwise hold a mount slew forever. Bench: a still finger
// on hold-IN for 10 s must keep moving; if it stutters, raise this.
constexpr uint32_t TOUCH_STALE_MS = 200;
// STANDIN(D23): the box ends any pad slew held longer than this (sends "stop"); press again to continue.
constexpr uint32_t PAD_HOLD_MAX_MS = 30000;
// STANDIN(D24): box focus moves are refused while an Alpaca client (SharpCap autofocus) moves the focuser and for
// this long after its last move, so a touch between AF steps can't spoil the V-curve. STOP still works.
constexpr uint32_t REMOTE_LOCK_MS = 5000;
// Moonlite over USB (docs/design/moonlite_usb.md): "host connected" = a frame within this long (drivers poll :GP#
// about once a second while connected). Board temperature sensor read period.
constexpr uint32_t MOONLITE_LINK_MS = 10000;
constexpr uint32_t TEMP_READ_MS = 2000;
constexpr uint32_t USB_KICK_MS = 200;  // re-arm USB TX this long after each protocol reply (hal_board.cpp)

// ---- Load detection (StallGuard SG_RESULT, relative to a learned baseline; lib/core/loaddet.h) ----
// STANDIN(D18): auto-zero PROBE (test loop, serial "az"). Slow, reduced current, sensitive. Used ONLY by the probe
// routine, never in normal running. Tonight's test decides speed, current and fraction.
constexpr double PROBE_START_MM = 1.5;        // each confirm cycle starts this far above the seek zero (warm-up +
                                              // baseline use ~0.55 mm at 0.5 rev/s)
constexpr double PROBE_OVERTRAVEL_MM = 0.8;   // hard limit: probe at most this far past the expected stop
// Defaults = the settings that passed on the bench 11-19 (10 confirms, sd 2.9 um). STANDIN(D18) until the camera-on and
// both-tilt runs. At 0.1-0.2 rev/s SG was too weak to see the stop.
constexpr double PROBE_RPS_DEFAULT = 0.50;    // motor rev/s (about 0.53 mm/s at the drawtube)
constexpr uint16_t PROBE_MA_DEFAULT = 250;    // RMS mA during the probe (torque cap into the stop). 11-22 on the scope
                                              // with the camera: 200 slipped/false-tripped, 350 wedged the stop and
                                              // drifted +45 um/cycle, 250 confirmed (3 touches, range 19.8 um)
constexpr float PROBE_FRAC_DEFAULT = 0.60f;   // trip below 60 % of the free-running baseline (averaged) ...
constexpr uint8_t PROBE_CONSEC = 3;           // ... for 3 samples in a row
constexpr uint32_t PROBE_SAMPLE_MS = 20;
constexpr uint32_t PROBE_WARMUP_MS = 600;     // ignore the start (acceleration)
constexpr uint16_t PROBE_BASELINE_N = 25;     // 0.5 s of free running learned as the baseline
constexpr int PROBE_CYCLES_MAX = 50;
// Seek (the author, 11-19: the saved/hand zero can't be trusted): the first probe runs inward from wherever the drawtube
// is, up to SEEK_MAX_MM (> full travel), until the load trips. That point becomes the zero (stop_bottom_mm). The
// confirm cycles (at least 2) must span no more than PROBE_CONFIRM_UM; their mean becomes the zero. Otherwise
// the position stays suspect. (First run: confirms sat ~27 um past the seek trip, range 11 um.)
constexpr double SEEK_MAX_MM = 20.0;
constexpr int AUTOZERO_CONFIRMS = 2;          // confirm probes when started from the UI (11-22: was 3)
// STANDIN(D18). 11-22 (the author): the zero only has to be good enough to place the soft limits (0 mm sits 0.5 mm above
// the stop), not repeatable to the focus zone; focus itself is found by SharpCap. Was 20, then 35 um.
constexpr double PROBE_CONFIRM_UM = 150.0;
// SG ripples with rotor position over one electrical cycle (4 full steps = 64 usteps): the probe averages SG over
// that distance (window = 64 usteps / speed / sample period, 1..16 samples). Bench 11-19: raw SG 16..42 at 0.1 rev/s.
constexpr int USTEPS_PER_ECYCLE = 4 * MICROSTEPS;
// STANDIN(D25): JAM limit in normal running: an upper safety limit on drag, deliberately much coarser than the
// probe (other weights, cold grease, a camera swap must not trip it). Checked only at cruise speed (>= 90 % of
// MAX_SPEED, steady SG) and not in the approach zone or a probe; stops at once (forceStop), marks STALL.
// Short moves never reach cruise, so they are not checked: their safety is the low run current and the
// approach-zone current cap near the ends.
constexpr float JAM_FRAC = 0.25f;             // trip below 25 % of this cruise segment's baseline ...
constexpr uint8_t JAM_CONSEC = 3;             // ... for 3 samples in a row (100 ms apart: 0.3 s)
constexpr uint16_t JAM_BASELINE_N = 3;
constexpr uint32_t JAM_WARMUP_MS = 200;

// ---- Button pod (MCP23017 on Wire1, SDA IO16 / SCL IO14; docs/design/button_pod.md) ----
// No INT line: the box polls. Each poll reads INTF/INTCAP too, so a change between polls is latched by the chip.
constexpr uint32_t POD_I2C_HZ = 100000;      // drop to 50 kHz if the bench shows read errors on the long cable
constexpr uint8_t POD_ADDR_FIRST = 0x20, POD_ADDR_LAST = 0x27;  // Waveshare board: pads open = 0x27
constexpr uint32_t POD_POLL_MS = 5;
constexpr uint32_t POD_PROBE_MS = 2000;      // look for a (re)connected pod this often
constexpr uint8_t POD_FAIL_LIMIT = 3;        // failed reads in a row = pod gone (any slew / hold is ended)
// STANDIN(D26): key timings.
constexpr uint32_t POD_DEBOUNCE_MS = 10;
constexpr uint32_t POD_SLEW_HOLD_MS = 50;    // a slew key must be held this long before the mount moves
constexpr uint32_t POD_HOLD_MS = 400;        // focus key: shorter = one step on release, longer = hold-to-drive (as touch)
constexpr uint32_t POD_MAX_PRESS_MS = 30000; // longer = stuck key: its action is ended, "pod key stuck" shown
constexpr uint32_t POD_LONG_MS = 2500;       // knob push held this long = knob menu (shorter = mode switch)
// STANDIN(D27): encoder type. EC11 with one full quadrature cycle per detent, resting with both contacts open.
// If the count moves once per two clicks, set HALF_STEP; if the knob runs backwards, set INVERT.
constexpr bool POD_ENC_HALF_STEP = false;
constexpr bool POD_ENC_INVERT = true;   // 11-22 (the author): the other way felt reversed. Now clockwise = + (down the
                                        // menu, values up, focus OUT in knob FOCUS mode)
// Knob FOCUS mode (menu): each click moves the focus by the knob step (Setup, default 10 um). Clicks are added up
// and sent as one move once the knob rests this long, so a quick spin is one smooth move, not a stop-start each click.
constexpr uint32_t POD_KNOB_SETTLE_MS = 150;  // STANDIN(D28)
constexpr uint8_t KNOB_FOCUS_UM_DEFAULT = 10;
constexpr uint8_t KNOB_FOCUS_UM_CHOICES[] = {2, 5, 10, 20, 50};

// ---- UI ----
constexpr uint8_t BACKLIGHT_PCT_DEFAULT = 12;  // UI design

// ---- Network ----
// STANDIN(D3): Wi-Fi AP defaults; the author sets the real password in Setup.
constexpr const char *AP_SSID_DEFAULT = "ScopeFocuser";
constexpr const char *AP_PASS_DEFAULT = "focus1234";
constexpr uint16_t ALPACA_PORT = 80;
constexpr uint16_t ALPACA_DISCOVERY_PORT = 32227;
// STANDIN(D4): pad link TCP port.
constexpr uint16_t PAD_PORT = 4031;
constexpr uint32_t PAD_HB_MS = 200;         // doc 10
constexpr uint32_t PAD_HB_TIMEOUT_MS = 500; // doc 10 (host side enforces)
// STANDIN(D4): link keepalive. Both sides send "ka" every PAD_KA_MS; once a side has seen the other's "ka" it
// drops a link that stays silent for PAD_SILENCE_MS (half-open TCP after a reboot or a Wi-Fi blip).
constexpr uint32_t PAD_KA_MS = 1000;
constexpr uint32_t PAD_SILENCE_MS = 3000;

constexpr const char *FW_VERSION = "0.1.0";

}  // namespace cfg
