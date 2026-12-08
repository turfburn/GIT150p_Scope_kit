# Firmware: handheld focus controller

PlatformIO project for the Guition JC4827W543 (ESP32-S3) in `firmware/focuser/`. It runs the touch UI, drives the
TMC2209, and exposes the focuser to the laptop two ways:

| Path | How | Laptop side |
|---|---|---|
| **USB (primary)** | Moonlite serial protocol over the board's native USB-C | ASCOM "MoonLite DRO" focuser driver → SharpCap (autofocus) or any ASCOM client |
| **Wi-Fi** | ASCOM **Alpaca** over the box's own access point (`ScopeFocuser`, 192.168.4.1), or a named network it joins first | Any Alpaca-aware client (SharpCap, N.I.N.A., ASCOM Remote) |

Features: touch jog (5 / 50 / 500 µm), go-to position, presets and "last good focus", every move finishing inward
(overshoot + return, so the thread clearance is always taken the same way), soft limits inside the mechanical
stops, StallGuard auto-zero against the bottom stop, battery gauge with a mandatory low-battery cut-off, driver
off between moves, a lock-out of on-box moves while the laptop is moving the focuser, and the optional button pod
(module 03). A dormant "pad link" (slew keys for a laptop relay) is behind **Setup > PAD LINK** (default OFF).

## Build

1. Install Python 3 and PlatformIO (`pip install platformio`).
2. From the repository root:
   ```
   python -m platformio run -d firmware/focuser          # build only
   python firmware/focuser/test/run_native.py            # laptop unit tests (needs: pip install ziglang)
   ```
   The first build downloads the pioarduino ESP32 platform and the libraries (Arduino_GFX, LVGL 8.3, TMCStepper,
   FastAccelStepper). Build output goes to `%USERPROFILE%/.pio-ws/` (set in `platformio.ini`; change it if you like).
3. Flash (board on USB-C):
   ```
   python -m platformio run -d firmware/focuser -t upload --upload-port COMx
   python -m platformio device monitor -d firmware/focuser -p COMx
   ```
   Partition table is `huge_app.csv` (no OTA) because the board has 4 MB of flash.

## First boot

1. Battery off, motor connected, then battery on (never plug the motor in live).
2. The re-zero prompt appears. Turn the focuser by hand to the bottom stop and choose **RE-ZERO**.
3. Wi-Fi: join `ScopeFocuser`. **Change the default password on the Setup screen.** Check
   `http://192.168.4.1/management/v1/configureddevices` lists the focuser.
4. Focus screen: tap OUT 50 µm. The drawtube should move out, then come back in (the inward finish). If it moves
   in first, change the direction setting (`DIR_HIGH_IS_OUTWARD` in `lib/core/config.h`).
5. USB: on the Setup screen set **USB: MOONLITE**, then pick the box's COM port in the MoonLite DRO driver.

## Settings to set for your build

| Setting | Default | Where | Notes |
|---|---|---|---|
| mm per motor turn | 1.0556 (2.0 mm thread × 38 / 72) | Setup | Different pinion or gear → recalculate |
| Bottom / top mechanical stop | −0.5 / 16.6 mm | Setup | Measure on your focuser |
| Soft limits | 0.0 / 15.0 mm | Setup | Must sit inside the stops (≥ 0.2 mm gap plus the overshoot) |
| Run current | 300 mA | Setup | 100–700 mA; raise only if moves stall |
| Overshoot | 150 µm | Setup | Must exceed your measured lost motion (thread clearance) |
| Battery warn / cut-off | 6.8 / 6.4 V | `config.h` | For a 2S pack; check against a meter (calibration on Setup) |
| Microsteps | 16 | `config.h` | Changing it rescales stored positions |
| Wi-Fi AP name / password | `ScopeFocuser` / stand-in | Setup | Change the password |

Position units: Alpaca and Moonlite step = 1 full motor step (≈ 5.28 µm). SharpCap's backlash compensation should
stay 0: the firmware already finishes every move inward.

## Code map

- `lib/core/`: plain C++ logic, unit-tested on the laptop: `config.h` (every tunable number), planner (inward
  finish), focuser state machine, settings (NVS), battery, Alpaca router, Moonlite parser, pad protocol.
- `src/`: ESP32 glue: display/touch/backlight/ADC, TMC2209 + FastAccelStepper, NVS, Wi-Fi + Alpaca HTTP +
  discovery, USB Moonlite, the LVGL screens in `src/ui/`.
- `docs/design/firmware_design.md`: the design; `docs/design/uncertainty.md` + `breadcrumbs.md`: every stand-in
  value and where it lives in the code (`tools/breadcrumbs.py --check` keeps them in sync).
- `host/`: laptop-side helpers for the Wi-Fi path (SharpCap autofocus bridge for the box's AF button, pad-link
  client). Not needed for the USB path.

## Known limits

- After a USB cable dropout, the MoonLite DRO driver can't reconnect until SharpCap and `ASCOM.Moonlite.Server` are
  restarted (a driver limitation; the box itself stays up).
- The laptop has one Wi-Fi radio: if the mount is on Wi-Fi too, use the USB path for the focuser.
