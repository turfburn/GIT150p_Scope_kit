# 07 — Strut stop pair and strut cable clips

The GTi 150P focuses coarsely by collapsing its two struts. A one-piece **bridged pair** of C-clips on both struts sets
one shared position for camera and eyepieces; identical stops on both struts avoid tilting the top ring, and the
focuser (module 01) does the fine focus. The **cord-ring version** adds three rings on the bridge that route the
camera's USB cable along the tube; for the plain version, the **cable clips** snap onto the bridge bar.

## Pictures

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

![Cord-ring strut stop pair (design render)](images/strut_stop_pair_r3_iso.png)

*Cord-ring strut stop pair (design render)*

![Strut cable clip (design render)](images/cable_clip_iso.png)

*Strut cable clip (design render)*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `strut_stop_pair_18p76.stl` | 1 | PLA+ | 0.16 | 3 | 15% | none | 4 mm | 126×231×19 | 14 | in use | standing; length set in SCAD (L) |
| `strut_stop_pair_18p76_r3_cord_rings.stl` | 1 | PLA+ | 0.16 | 3 | 15% | none | 4 mm | 117×228×19 | 14 | untested | low bar + 3 built-in cord rings; replaces the clips |
| `cable_clips_x6.stl` | 1 | PETG | 0.16 | 4 | 15% | none | no | 59×29×12 | 6 | untested | r2; r1 popped off the bar |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `07A_strut_stop_1.3mf` | 1 | PLA+ | 126×231 | needs a bed larger than 220 mm |
| `07A_strut_stop_2.3mf` | 1 | PLA+ | 117×228 | needs a bed larger than 220 mm |
| `07B_cable_clips.3mf` | 1 | PETG | 59×29 |  |

Strut stops print standing (clip axis vertical) with a brim. Their length is set by whole 0.16 mm layers
(0.2 + n × 0.16), so print them at **0.16 mm layers with a 0.2 mm first layer** to keep the length exact.

## Choose your stop length

The right length depends on your camera / eyepiece stack and focuser travel. The 18.76 mm stop puts the author's
SV705C camera, 25 mm and 7 mm eyepieces all inside the focuser's travel with an M42F→M48M adapter and the v2.5d
eyepiece insert.

1. Start with 18.76 (or a longer one: the GTi's own struts set the long end).
2. Focus the camera and an eyepiece and note the focuser position `t` for each.
3. Centre them in the travel. Focus positions move one for one with the stop length (a 1 mm longer stop puts both
   focus points 1 mm further out), so for the 0–15 mm travel:
   **new length = old length + 7.5 − (t_camera + t_eyepiece) / 2**. Round to 0.2 + n × 0.16.
4. Build the new length: `python tools/build.py strut_stop_pair` after adding `// @variant stop_XX: -D L=XX` to
   `cad/parts/strut_stop_pair.scad` (use 0.2 + n × 0.16).

Variants already defined: 19, 21, 23, 25, 18.76.

## Assembly

- Snap the pair on by rotating it a few degrees about the tube axis (both clip mouths face the same way), then collapse
  the struts onto it.
- Cable clips: push onto the bridge bar along the tube axis, press the cord into the ring from the side. Keep clear of
  the length label.

## Measure your scope

Struts Ø15.0 mm, centres 102.7 mm from the tube axis (author's scope). Bar thickness and the bar's gap to the tube on
the cord-ring version are stand-ins.

## Status

- 18.76 stop pair: in use.
- Cord-ring version (r3) and cable clips r2: designed, not printed yet (r1 clips held the cord but popped off the bar).

## Source

`cad/parts/strut_stop_pair.scad` (`-D L=<length>`), `cad/parts/cable_clip.scad` (single / six / double).
