# 03 — Tripod-leg button pod

A wired pod for gloved, cold-night use: seven keys (slew N / S / W / E, focus IN / OUT, STOP) and an EC11 knob with a
push switch, under glow-in-the-dark keycaps with black inlaid icons. It has no processor of its own: an MCP23017 I²C
expander is polled by the module 02 controller over a 4-wire cable. The pod hangs on a clamp around a tripod leg.

## Pictures

![Button pod with glow keycaps, next to the controller](images/photo_controller_and_pod.jpg)

*Button pod with glow keycaps, next to the controller*

![The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top](images/photo_full_setup.jpg)

*The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top*

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

![How the pod goes together (design render of an earlier revision: shallow tub, plain caps)](images/pod_r3_exploded.png)

*How the pod goes together (design render of an earlier revision: shallow tub, plain caps)*

![Glow keycaps with their icons (design render)](images/pod_caps_glow_icons.png)

*Glow keycaps with their icons (design render)*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `pod_tub_deep.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | no | 84×182×34 | 100 | confirm |  |
| `pod_deck.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | no | 84×182×14 | 56 | in use |  |
| `leg_clamp_a.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | 4 mm | 52×22×54 | 28 | in use |  |
| `leg_clamp_b.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | 4 mm | 52×19×54 | 19 | in use |  |
| `clamp_knob.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | no | 32×32×16 | 15 | in use |  |
| `board_keeper.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | no | 24×5×25 | 1 | in use |  |
| `cable_clamp.stl` | 1 | PETG-GF | 0.16 | 4 | 20% | none | no | 22×7×5 | 1 | in use |  |
| `keycap_n.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_n__COLOUR2_N_icon_black.stl` (same origin; filament 2) |
| `keycap_s.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_s__COLOUR2_S_icon_black.stl` (same origin; filament 2) |
| `keycap_e.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_e__COLOUR2_E_icon_black.stl` (same origin; filament 2) |
| `keycap_w.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_w__COLOUR2_W_icon_black.stl` (same origin; filament 2) |
| `keycap_in.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_in__COLOUR2_IN_icon_black.stl` (same origin; filament 2) |
| `keycap_out.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 24×24×7 | 2 | in use | second colour `keycap_out__COLOUR2_OUT_icon_black.stl` (same origin; filament 2) |
| `keycap_stop.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 28×28×7 | 2 | in use | second colour `keycap_stop__COLOUR2_STOP_icon_black.stl` (same origin; filament 2) |
| `knob_glow_insert.stl` | 1 | PLA (glow) | 0.16 | 3 | 25% | none | no | 32×32×16 | 14 | in use | second colour `knob_glow_insert__COLOUR2_KNOB_icon_black.stl` (same origin; filament 2) |
| `light_pipes.stl` | 1 | translucent PLA | 0.16 | 4 | 20% | none | no | 78×175×4 | 4 | in use | flange down |
| `boot_clip.stl` | 1 | PETG | 0.16 | 4 | 20% | none | no | 11×12×2 | 0 | in use |  |
| `led_reflector.stl` | 1 | white PETG | 0.16 | 4 | 20% | none | no | 71×169×1 | 9 | in use | or white card |
| `pod_cable_boot.stl` | 1 | TPU | 0.16 | 3 | 25% | none | no | 40×28×11 | 3 | in use |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `03A_body_1.3mf` | 4 | PETG-GF | 182×202 |  |
| `03A_body_2.3mf` | 3 | PETG-GF | 90×32 |  |
| `03B_glow_caps.3mf` | 8 | PLA (glow) | 185×62 |  |
| `03C_light_pipes.3mf` | 2 | translucent PLA | 194×78 |  |
| `03D_reflector.3mf` | 1 | white PETG | 169×71 |  |
| `03E_boot_TPU.3mf` | 1 | TPU | 40×28 |  |

Keycaps are two-colour: glow PLA body + black icon (`__COLOUR2_` files). On a single-colour printer, print the bodies
only and paint the icon recess, or pause and swap filament at the icon layers.

## Hardware

| Item | Qty | Notes |
|---|---|---|
| Waveshare MCP23017 IO Expansion Board (38.5 × 23.5 mm) | 1 | Address 0x27 (pads open); has 10 kΩ pull-ups |
| Kailh Box Jade (clicky, MX footprint) key switches | 7 | 14.0 mm plate cutout, 1.5 mm ledge; wired normally-open to GND |
| EC11 rotary encoder with push, M7 bushing + nut + lock washer | 1 | Anti-rotation tab left uncut |
| 2.7 kΩ resistors | 2 | Extra SDA / SCL pull-ups at the module (≈ 2.1 kΩ with the board's 10 k) |
| Red LEDs + 1 kΩ resistors | 4 + 5 | Glow "recharge" light under the caps; two brightness levels from two expander pins. 5 mm LED size is a stand-in |
| Shielded 4-core cable, 5.5 mm OD, 1–1.5 m | 1 | 3V3, GND, SDA, SCL; shield to GND at the box end only; hard-wired both ends |
| M2.5×8 thread-forming screws | 8 | Deck to tub |
| M2.5×6–10 socket head | 2 | Cable clamp bar |
| M3×10 + M3 heat-set inserts | 4 + 4 | Leg clamp (heads on half B, inserts in half A) |
| 1 mm foam | — | Leg-clamp lining |

Input map (MCP23017): A0–A3 slew N/S/W/E, A4 IN, A5 OUT, A6 STOP, A7 LED dim (output), B0/B1 encoder A/B, B2 encoder
push, B3 LED bright (output), B4–B7 spare. Box side: SDA IO16, SCL IO14, 3.3 V and GND.

## Assembly

1. Heat-sets into leg-clamp half A; line the bore with 1 mm foam; clamp it on the leg with 4× M3×10.
2. Snap the switches into the deck; fit the encoder (nut + lock washer); push the light pipes up from below.
3. Wire switches and encoder (normally open to GND) to the expander; fit the pull-ups; snap the LEDs into their floor
   cradles and wire them.
4. Expander components-up on its two standoff pins; keeper on top (the deck presses it down).
5. Cable through the TPU boot halves into the end-wall notch; clamp bar with 2× M2.5. Reflector on the floor.
6. Close the deck with 8× M2.5×8; press on the caps and the knob.
7. At the box: the cable enters through the case's bottom boot. Connect only with power off.
8. Slide the pod down onto the leg clamp's rail until it lands on the end stop; lift to remove.

## Measure / adapt

- The leg clamp fits a **round Ø30 mm leg** (bore 31.6 with 1 mm foam). Change it in `cad/lib/pod.scad` for yours.
- If the clamp rail prints fat it can wedge: sand the flanks or raise `RAIL_CLR`.
- The knob's press bore is Ø5.9 for the EC11 shaft (try 5.8 / 6.0); PLA+ knobs can crack in the cold.

## Status

- Printed, wired and working with the controller: every key, one count per encoder click, short push and 2.5 s menu,
  LEDs off / dim / bright.
- The deeper tub in this set is the latest revision (status: confirm). The slew keys need the controller's dormant
  "pad link" and a laptop relay, which doesn't exist today; focus keys and the knob work stand-alone.

## Source

`cad/parts/`: `pod_tub`, `pod_deck`, `pod_leg_clamp_a`, `pod_leg_clamp_b`, `pod_knob`, `pod_keeper`, `pod_clamp`,
`pod_pipes`, `pod_boot`, `pod_boot_clip`, `pod_reflector`, `pod_caps`. Geometry in `cad/lib/pod.scad` and
`cad/lib/pod_caps.scad`. Design notes: `docs/design/button_pod.md`.
