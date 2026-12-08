# Electronics: handheld focus controller

The controller is a 4.3" ESP32-S3 touch panel with a TMC2209 stepper driver on a small perfboard carrier, powered
by a 2S Li-ion pack, in the module 02 case. It drives the module 01 focuser's NEMA 17 pancake motor and talks to the
laptop over USB (Moonlite protocol) or Wi-Fi (ASCOM Alpaca).

You don't need this controller to use the focuser mechanics: any focus controller that drives a bipolar NEMA 17
(myFocuserPro2, a commercial unit, ...) will do. Use the motor numbers below to set it up.

## Bill of materials

| Qty | Part | Notes |
|---|---|---|
| 1 | Guition **JC4827W543** 4.3" 480×272 IPS, ESP32-S3-WROOM-1 N4R8 (4 MB flash, 8 MB PSRAM), NV3041A over QSPI, GT911 touch | **Beware the look-alike ESP32-4827S043**: different panel interface and pins. Vendor documents often mix them up. Don't take pins from a source that names the other model |
| 1 | BIGTREETECH TMC2209 V1.3 module | MS1/MS2 low → UART address 0; current and microsteps set over UART |
| 1 | StepperOnline **17HS08-1004S** NEMA 17 pancake | 1.8°, 1.0 A/phase, 3.7 Ω, 4.5 mH, 0.16 N·m, Ø5 mm D-shaft, M3 on 31 mm |
| 1 | 2S Li-ion pack, 7.4 V nominal (6.0–8.4 V) | The author used a CyberBrick 2S 14500 800 mAh pack (has a protection board). Swap packs; never parallel them |
| 1 | Small slide/lever switch module (the author used an "XA007" module; the case has a boss for it) | Between pack and everything else |
| 1 | Fuse holder + 1 A fuse, or 1.1 A PTC | Pack lead, before the switch |
| 1 | **Adjustable** MP1584EN buck module | Set so the display's P1 reads **5.05–5.15 V at full load** (backlight 100 %, Wi-Fi on), never above 5.3 V. A fixed "5 V" module gave 4.58 V at P1 and the display misbehaved: the board's own 3.3 V path drops out below ≈ 4.65 V in |
| 1 | D1 Schottky 1N5817 / 1N5819 / SS34 (not 1N400x) | Buck output → P1 5 V. Blocks USB 5 V from back-feeding the buck, so USB and battery can be connected together |
| 1 | 100 µF electrolytic, 16 V minimum for a 2S pack (25–35 V if you ever run VM at 12 V) | Across the driver's VM / GND |
| 1 | 10 kΩ | EN pull-up to 3.3 V (driver off at boot) |
| 1 | 1 kΩ | Inline in the UART TX line |
| 1 + 1 | 100 kΩ 1 % + 33 kΩ 1 % | Battery divider to IO9 |
| 1 | 4 × 6 cm double-sided perfboard, 2 × 1×8 female headers | Driver carrier (layout in `docs/design/carrier_assembly.md`) |
| 1 + 1 | JST-XH 2-pin and 4-pin + leads | Pack in, motor out on the carrier |
| 3–4 | 4-pin 1.25 mm pigtails | Display headers P1–P4 |
| 1 | Shielded 4-core cable, 5.5 mm OD, < 1.2 m | Motor cable, hard-wired through the case's TPU cable boot (no connector). Shield to driver GND at the box end only; keep each coil pair together |
| 1 | Shielded 4-core cable, 5.5 mm OD, 1–1.5 m | Button pod cable (3.3 V, GND, SDA, SCL), hard-wired at both ends |
| 4 + 4, 4 + 4, 4 | M3×10 + M3 heat-sets (case), M3×8 + M3 heat-sets (cleat), M2.5×8 thread-forming (carrier standoffs) | See module 02 |
| — | Button pod parts | See module 03 |

## Pin plan (JC4827W543)

| Function | GPIO | Header |
|---|---|---|
| TMC2209 STEP | IO6 | P3 |
| TMC2209 DIR | IO7 | P3 |
| TMC2209 EN (active low, 10 kΩ pull-up to 3.3 V) | IO15 | P3 |
| TMC2209 PDN_UART, TX through 1 kΩ | IO17 | P4 |
| TMC2209 PDN_UART, RX direct | IO18 | P4 |
| Battery sense (100 k / 33 k divider) | IO9 (ADC1) | P2 |
| Button pod I²C SDA / SCL (no interrupt line, polled) | IO16 / IO14 | P3 / P2 |
| 5 V in, GND | — | P1 (VIN, TX, RX, GND as metered from pin 1) |

- **IO46** is a strapping pin: never use it. **IO5** carries the board's own 1S battery divider; leave it alone.
- Used by the board itself: QSPI display 47 / 21 / 48 / 40 / 39 / 45, backlight IO1, touch 8 / 4 / 3 / 38,
  PSRAM 33–37.
- The board's BAT connector and charger are **1S only**: leave them empty.
- Meter every header against the board's silkscreen before wiring. The author's metered order: P4 from pin 1 =
  GND, 3V3, IO17, IO18; P1 = VIN, TXD, RXD, GND.

## Power path

```
2S pack → fuse → switch ─┬─→ TMC2209 VM (+100 µF)
                         └─→ MP1584 buck (set 5.05–5.15 V at P1) → D1 → display P1 5 V
                         └─→ 100 k / 33 k divider → IO9
```

The firmware warns at 6.8 V and cuts the driver at 6.4 V (pack voltage). Those are starting values; check them
against your pack and meter.

## Motor wiring (17HS08-1004S → TMC2209)

| Motor lead | Driver pin |
|---|---|
| Black (A+) | 1A |
| Green (A−) | 1B |
| Red (B+) | 2A |
| Blue (B−) | 2B |

Measure each coil first (≈ 3.7 Ω). If the drawtube moves the wrong way, the firmware has a direction setting; you
don't need to rewire.

## Driver settings that matter

- Run current **≤ 0.7 A RMS**; start at **≈ 300 mA** and raise it only if moves stall. StealthChop, 16 microsteps.
- **Hold current 0**: the focuser thread self-locks, so the driver is switched off between moves (cool, silent,
  saves the battery).
- Every move finishes **inward** (overshoot past the target, then come back in) so the thread clearance is always
  taken up the same way.

## Safety rules

1. **Never connect or disconnect the motor while the driver has power.** It kills TMC2209s.
2. Before the display sees buck power: meter the buck output at 7.4 V in, and P1's polarity.
3. Driver enable is held off (EN high) at boot and on any fault or low battery.
4. Keep the low-battery cut-off unless your pack has a protection board you have checked.
5. Start coil current low (≈ 30 % of the motor's rating).

## More detail

- `docs/design/carrier_assembly.md`: the perfboard carrier, hole by hole, with the order of operations and the
  checks to run before plugging anything in.
- `docs/connections.md`: how the box, laptop, mount and cameras connect (USB hub at the scope, fiber USB to the
  laptop).
- `docs/FIRMWARE.md`: building, flashing and first-boot settings.
