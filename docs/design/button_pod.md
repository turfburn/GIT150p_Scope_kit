# Button pod: physical controls for mount and focus (design note, 2026-11-19)

Status (2026-11-22): **pod printed and being wired (the author); firmware written and built, not flashed** (see
"Firmware" below). This is an optional add-on for gloved and cold
use. It is a wired pod with keyboard-switch buttons and a rate knob, powered and read by the handheld. Phase: after
the box is on the scope.

**Chosen:**
- MCP23017 module (5 V/3.3 V board, PH2.0 lead);
- WWZMDiB EC11 6-pack (5 pins, push switch, nut-mount);
- Kailh Box Jade 10-pack (clicky, 3-pin, IP56);
- printed keycaps, plate and knob;
- glow-panel lighting.
Mechanical brief for the CAD session (enclosure, plate, caps, knob, glow windows, box socket):
`3d prints/telescope/knowledge/16_button_pod.md`.
The author already has the shielded cable, connector kits, resistors and capacitors. Noise is not a concern (no star parties).

## Why this shape
- **No second controller.** An MCP23017 I²C expander (16 inputs, internal pull-ups, interrupt-on-change) sits in the
  pod. The handheld reads it as a second I²C bus. The pod has no firmware, no flashing, and draws about 1–2 mA.
- **Rates on a knob, not on buttons.** A detented encoder with a push switch:
  - turn it to change the mount rate, or the focus step when in focus mode;
  - push it to switch the knob between mount and focus;
  - the screen shows the value.
  Rates cost 3 inputs, not a bank of buttons.
- **Pins (revised 2026-11-19):** IO5 is **not** free: the board ties it to its 1S battery divider through R25 (0 Ω),
  which would put a ~25 kΩ source of 0.75 × V(BAT) on the line. That leaves IO14 and IO16, so the pod runs **without
  INT**: the firmware polls the MCP23017 instead (below). Both harness wires already exist, cut and insulated on the
  P2/P3 pigtails (carrier plan step 6). INT can be added later on IO5 only after removing R25.
- A wireless pod (ESP32-C3 or the CyberBrick) would draw 20–80 mA and needs firmware. Only worth it if the cable is a
  problem. If this pod is built, open decision 3 (CyberBrick firmware) may no longer matter.

## Connections
| Pod signal | Handheld pin | Header | Note |
|---|---|---|---|
| 3V3 | 3.3 V | **P5-2** | P5 power pins only: P5-3/4 are IO17/IO18, the driver UART. **Meter P5 first** (not checked separately; schematic says parallel to P4). Through 22–33 Ω in the pod (below). |
| GND | GND | P5-1 | |
| SDA | IO16 | P3-4 | `Wire1.begin(16, 14)`. Moved off IO5 (2026-11-19). |
| SCL | IO14 | P2-3 | |
| INT | — | — | Not wired: no free pin. Firmware polls instead. Optional later: IO5 (P2-4) after removing R25. |

- **No panel connector (the author, 2026-11-22):** the pod cable is hard-wired. It enters the box through the TPU
  strain-relief boot and the case's U-notch, and plugs onto the header pigtails inside (P5-1/2, P3-4, P2-3).
  No exposed pins, so no risk of mating with the motor's GX12-4. Connect/disconnect inside the box only with power off.
- **Pod 3V3 feed: 22–33 Ω in series, in the pod, plus 10 µF + 100 nF at the module** (2026-11-19). Drop is
  ~0.15 V at 5 mA. A crushed cable or a bent pin then can't pull the box's 3V3 rail down (which would reset the
  ESP32 and the driver logic mid-move).
- **ESD parts dropped (2026-11-22):** the 100 Ω series resistors and diode clamps were for a panel plug with
  pins a charged glove could touch. With a hard-wired cable the only exposed metal is the pod's switches and knob
  (plastic caps), so they are left out. The 22–33 Ω feed and 10 µF are optional too (the board has 100 nF on VCC).
- **SDA/SCL pull-ups: about 2.2 kΩ total** (2026-11-19; was 3–4.7 kΩ). A 1.5 m multi-core cable without SDA/SCL as
  a twisted pair is ~250–280 pF, so 3.2 kΩ gives a ~0.75 µs rise time against the 1 µs limit at 100 kHz.
  **Check the module first:** 10 kΩ on board → add 2.7 kΩ in parallel (≈ 2.1 kΩ); 4.7 kΩ on board → add 3.9 kΩ
  (≈ 2.1 kΩ); 2.2 kΩ or less → add nothing. ~1.5 mA per line when low, inside the 3 mA limit. Run at 100 kHz; drop
  to 50 kHz if errors show. Keep SDA and SCL apart in the cable (GND or 3V3 between them). Bond the shield to GND at
  the box end only.

## Module as received (Waveshare MCP23017 IO Expansion Board, schematic checked 2026-11-21)
From Waveshare's schematic (MCP23017-IO-Expansion-Board-Schematic.pdf, 2018) and the board's silkscreen:
- PH2.0 lead: **red VCC, black GND, blue SDA, yellow SCL, orange INTA, green INTB** (INTA/INTB unused: insulate).
- On board: **10 kΩ pull-ups on SDA and SCL** (R3/R4), 100 nF on VCC (C1), RESET pulled up 10 kΩ + 100 nF
  (R2/C2, not on the lead), PWR LED through 10 kΩ (≈ 0.1 mA, already dim). No level translator or series
  resistors on the schematic despite the product page; the chip simply runs at VCC (3.3 V here).
- A0–A2: 10 kΩ pull-ups, pads short to GND. **Pads open = address 0x27** (default). Firmware scans 0x20–0x27.
- So the only pod-side part that matters is the extra **2.7 kΩ on SDA and SCL** (10 k ∥ 2.7 k ≈ 2.1 kΩ) for the
  long cable. The 22–33 Ω feed, the 10 µF and the 100 Ω / diode ESD parts are optional insurance.

## Input map (MCP23017, all inputs, internal pull-ups, buttons to GND)
| Port | Input | Port | Input |
|---|---|---|---|
| A0 | Slew N | B0 | Encoder A |
| A1 | Slew S | B1 | Encoder B |
| A2 | Slew W | B2 | Encoder push (mount ↔ focus) |
| A3 | Slew E | B3 | **LEDs bright, output** (see note) |
| | | B4–B7 | spare (4) |
| A4 | Focus IN | | |
| A5 | Focus OUT | | |
| A6 | STOP | | |
| A7 | **LEDs dim, output** (see note) | | |

**Interior LEDs (11-22, A7 + B3):** 4 red 5 mm, each 3V3 → 1 kΩ → LED; all cathodes on one wire that goes straight
to B3 and through one shared 1 kΩ to A7. B3 low = bright (~1.4 mA each, 5.6 mA), A7 low = dim (~0.28 mA each,
~1.1 mA), neither = off. **An LED pin that isn't lighting them is an input, never driven high** (B3 high with A7 low
puts the LEDs out and pushes 3.3 mA from B3 into A7). Firmware keeps OLAT = 0 on both and picks the level with IODIR;
both pins stay out of the change latch. Level is a Setup-page button, POD LIGHTS: OFF / DIM / BRIGHT
(the author 11-22), saved in settings (default dim) and re-applied at every pod detect. Mechanical side: `3d prints/telescope/knowledge/16_button_pod.md` ("Wiring, two brightness levels").

Wire every key switch and the encoder push as **normally open to GND**: a broken wire then reads as "never pressed",
so nothing moves. Box Jade switches have two contact pins; polarity doesn't matter.

## Firmware (written 2026-11-22, built, native tests pass; not flashed)
Code: `lib/core/pod.{h,cpp}` (logic, laptop-tested in `test/test_pod.cpp`), `src/hal_pod.{h,cpp}` (MCP23017 on
Wire1 at 100 kHz), `App::podTick` in `src/app.cpp`, toasts, the stuck-key banner, the hand-control screen and the knob menu in `src/ui/ui.cpp`. Constants in
`config.h` (POD_*; timings STAND-IN D26, encoder type D27).
- Scans 0x20–0x27 at boot and every 2 s; sets all pins to inputs with pull-ups and the change latch on, and checks
  the setup read-back. 3 failed reads in a row = pod gone: any slew or hold it started is ended.
- Focus keys use a new move source (`Source::Pod`): **touch lock doesn't block the pod** (it locks the screen), but
  the SharpCap lockout (D24) and every hard inhibit still do.
- Knob: mount mode sends `rate+`/`rate-`; focus mode steps the jog size (5 / 50 / 500 µm). A toast shows what the
  knob set; "Button pod connected/disconnected" toasts on detect/loss. Slew keys with no laptop link: toast "No
  laptop link for slews".
- Serial log: `[pod] MCP23017 at 0x27`, `[pod] lost`, `[pod] key stuck`.
- **Knob push (11-22, the author):** short push (< 2.5 s, on release) switches the knob between mount rate and focus step;
  **push and hold 2.5 s** opens the knob menu (the author 11-22, was 1 s) (STAND-IN D26).
- **Hand-control screen (11-22, the author):** any pod key or knob click shows a full screen (status bar stays): the slew
  cross with STOP (held keys light), "SLEWING N" / mount rate / "No laptop", focus position, IN / OUT (lit while held),
  step size and MOVING, a knob box (what it sets now; lit while pushed) and a footer (link, SharpCap moving, stuck
  key). Back to the previous screen 10 s after the last pod input (held key or running slew keeps it up) or on a tap
  (the tap does nothing else). STAND-IN D28. The knob toasts are skipped while it is up.
- **Knob menu (11-22, the author):** turn = move the highlight; click = select; click again = deselect. Value rows (Focus
  step, Pod lights, Brightness, Touch lock): select = edit, turn changes it live, click = done. Action rows
  (Autofocus and Bahtinov via SharpCap, Go to Camera / Visual / Last Good, Save Last Good): select = armed ("click =
  GO"), click again does it, a turn cancels. Closes on a hold, the Exit row, a tap, or 30 s idle (D28). Slew, focus
  and STOP keys keep working while it's open. Menu go-tos use `Source::Pod` (touch lock doesn't block them).
- **Knob FOCUS mode (11-22, the author):** menu row "Knob mode" switches the knob between RATE / STEP (push switches,
  as above) and FOCUS. In FOCUS each click moves the focus by the knob focus step (+ = out, clockwise), a short push
  does nothing, and the hold still opens the menu. Clicks are summed and sent as one move once the knob rests 150 ms
  (D28). The step (2 / 5 / 10 / 20 / 50 µm, default 10) is set in the menu ("Knob focus step") or on Setup ("Pod knob
  focus"). Mode and step are saved (old settings padding, no version bump).
- **Knob direction reversed (11-22, the author):** `POD_ENC_INVERT = true`, clockwise = down the menu / values up / out.
- **Hold-to-drive speed (11-22, the author):** IN/OUT held (pod and touch) now cruises at 1.25 rev/s (≈ 1.3 mm/s), was the
  full 2 rev/s (`HOLD_SPEED_USTEPS_S`, D1). Taps, go-tos and the settle legs keep the normal speed.

Rules it implements:
- Probe the MCP23017 at boot and on a 2 s retry. If it is absent, nothing changes.
- No INT line (no free pin): poll the MCP23017 every 5 ms. Read INTF/INTCAP as well as GPIO, so a change between
  polls is latched by the chip and not missed (one 4-byte read ≈ 0.4 ms at 100 kHz). Debounce 10 ms. Encoder:
  quadrature decode from the latched A/B changes.
- Slew keys must be held 50 ms before a move starts, so a glove brushing past doesn't nudge the mount. STAND-IN.
- Slew buttons behave like the on-screen pad: press = move, release = stop, the same `hb` link.
- Focus buttons behave like the on-screen IN/OUT: tap = one step, hold = drive. Every move still ends inward.
- **Maximum continuous press, STAND-IN 30 s.** A stuck or frozen button stops the move and shows "pod button stuck".
  The heartbeat timeout can't catch this, because the link is healthy.
- A button already held at boot or at pod detect is ignored until released.
- No new library: MCP23017 register access is about 30 lines on `Wire1`.

## Power
| Load | Current |
|---|---|
| MCP23017 | ~1 µA idle, < 1 mA active |
| I²C pull-ups (only while a line is low) | ≤ 1 mA each |
| Internal pull-ups on pressed buttons | ~33 µA each |
| Glow LEDs (below) | 0.2–1 mA each, 1–4 LEDs |
| **Total** | **< 6 mA from 3V3** |

Nothing to worry about next to the ESP32's Wi-Fi peaks (~350 mA) and the backlight.

## Glow panel (lighting)
Unlit switches. The pod's inside is lit very dimly, and the light comes out through printed translucent shapes: a ring
around each key, arrows, N/S/E/W, the STOP ring.
- **Print:**
  - opaque black body with translucent windows (natural or clear PETG), 0.6–1.0 mm thick, multi-material or glued
    inlays;
  - black internal walls, so light leaves only through the shapes;
  - white or light floor as the reflector.
- **Light source, first try:** the MCP23017 module's own power LED. Mount the module with the LED facing the white
  floor, away from the windows, so the light bounces.
  - Usable only if it is **red**. If it is green or blue, cover it and use added LEDs.
  - Its resistor (probably ~1 kΩ, 1–2 mA) will likely be too bright. Swap it for 10–22 kΩ, or cut the trace and fit a
    trimmer.
  - It is always on (tied to the board's power); firmware can't switch it.
- **If one LED leaves dark corners:** add 1–3 red 3 mm LEDs (620–630 nm).
  - Face them at the floor, at least 10 mm from the windows.
  - Each runs from 3.3 V through 470 Ω plus a 10 kΩ trimmer. Set the brightness once, in the dark.
  - To let firmware switch them, feed them from a spare MCP23017 output; a few mA total is fine. **Done 11-22: A7 dim / B3
    bright** (see the interior LEDs note above the port table).
- The MCP23017 has no PWM, so firmware can't dim the glow.

## Parts list
| Qty | Part | Status | Notes |
|---|---|---|---|
| 1 | MCP23017 module (Waveshare), with PH2.0 lead | have | Address 0x27 (pads open); 10 kΩ pull-ups on board |
| 1 | EC11 encoder 6-pack, 5 pins with push switch, knob caps | ordered | One for the pod, five spares. Check detents per turn and shaft type |
| 7 (of 10) | Kailh Box Jade, clicky, 3-pin, IP56 | ordered | N/S/E/W, IN, OUT, STOP. Snap into a printed plate, hand-wired |
| — | Ceramic and electrolytic capacitor kits | ordered | 100 nF + 10 µF at the module (if it has none) |
| 7 + 1 | Printed keycaps (MX cross stem) and gloved knob ≥ 30 mm | to print | Dished or raised-arrow caps 20–24 mm; STOP bigger or a different shape |
| 1 | Printed switch plate, 14.0 mm square cutouts, 1.5 mm thick | to print | Test-print the cutout first; shroud ring around each key |
| 1 | Printed enclosure: black body, translucent windows | to print | Cross layout for N/S/E/W, IN/OUT pair, STOP apart, knob on top |
| 2 | 2.7 kΩ or 3.9 kΩ | have? | SDA/SCL pull-ups to reach ≈ 2.2 kΩ total, depending on the module's own |
| 1 | 22–33 Ω | have | Series in the pod's 3V3 feed |
| 1 + 1 | 10 µF + 100 nF | have | At the module, after the 22–33 Ω |
| 2 | 100 Ω | have | Series in SDA/SCL (box end) |
| 0–4 | 1N4148 or small Schottky | check | ESD clamp until a TVS array is bought |
| 0–3 | Red 3 mm LED + 470 Ω + 10 kΩ trimmer | check | Glow, only if the module LED isn't enough |
| 1 pair | 4-pin (or larger) panel connector + plug, **not GX12** | have (kits) | Must not mate with the motor's GX12-4 |
| 1–1.5 m | Shielded multi-core cable | have | 3V3, GND, SDA, SCL; shield to GND at the box only |
| 0–1 | SRV05-4 or similar 4-line TVS | optional | ESD clamp at the box connector |
| — | Heat-shrink, cable gland / strain relief | have | |

Box side: the cable plugs onto the existing cut P2-3 (IO14, SCL) and P3-4 (IO16, SDA) pigtail wires, plus a new
pair from P5 pins 1–2 (GND, 3V3). No series resistors. P2-4 (IO5) stays unused.

## Open before building
- ~~Meter P5~~ done 11-22. ~~Panel socket~~ none (hard-wired cable). ~~Module LED / pull-ups~~ done 11-22.
- First flash with the pod: check the `[pod]` log line, each key, one knob count per click and its direction (D27).
- EC11: detents per turn and shaft type (D or knurled) for the printed knob.
- The pod uses all three spare GPIOs, so the DS18B20 pencilled onto a spare has no pin left. If temperature is still
  wanted, use an I²C sensor on the same bus instead (for example a TMP117 or SHT40, in the box or the pod).
