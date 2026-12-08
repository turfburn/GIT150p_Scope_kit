# 01 — Geared focuser v2.7b (direct-drive NEMA 17 pancake)

Replaces the Virtuoso GTi 150P's stock helical focuser. A printed **stator** threads onto the OTA's focuser boss.
A geared **nut** (module 1, 72 teeth) turns on a 58 × 2 mm buttress thread around it and moves a keyed,
non-rotating **drawtube** that slides on three O-rings. A NEMA 17 pancake stepper drives the nut directly through a
38-tooth pinion.

- **Travel:** 15 mm usable (soft limits 0–15), mechanical stops at about −0.5 and 16.6 mm.
- **Resolution:** 2.0 mm per nut turn × 38/72 = 1.0556 mm per motor turn ≈ **5.3 µm per full step**; the critical
  focus zone at f/5 is about ±34 µm, so ≥ 6 steps across it.
- **Self-locking thread:** the motor needs no holding current, and the focuser can't creep under a camera.
- The camera threads into the drawtube crown through an M42F→M48M adapter; eyepieces sit in a printed 1.25"
  insert. Camera and eyepieces share one strut-stop position (module 07).

## Pictures

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

![Drive layout: NEMA 17 pancake, z38 pinion and z72 ring gear (design render of v2.7; the shipped v2.7b arm is taller)](images/v27_review_iso.png)

*Drive layout: NEMA 17 pancake, z38 pinion and z72 ring gear (design render of v2.7; the shipped v2.7b arm is taller)*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `stator.stl` | 1 | PETG | 0.12 | 3 | 30% | none | no | 58×58×33 | 35 | in use | lip down; 0.12 layers for the 2 mm boss thread |
| `drawtube_3oring.stl` | 1 | PETG | 0.16 | 3 | 30% | tree, critical only | 4 mm | 65×65×46 | 35 | in use | crown down; supports only where painted (see guide); painted support regions kept in the Orca 3MF |
| `nut_z72.stl` | 1 | PLA+ | 0.12 | 3 | 30% | none | no | 74×74×11 | 14 | in use | flat, ring pocket up |
| `snap_ring.stl` | 1 | PLA+ | 0.12 | 3 | 15% | none | no | 68×68×7 | 1 | in use |  |
| `eyepiece_insert_v25d.stl` | 1 | PLA+ | 0.16 | 3 | 15% | none | no | 50×50×15 | 16 | in use | collar top down; built from SCAD (v2.5d, 10 mm collar) |
| `motor_frame_nema17p.stl` | 1 | PETG | 0.16 | 3 | 30% | none | no | 109×72×10 | 20 | in use |  |
| `motor_arm_v27b.stl` | 1 | PETG | 0.16 | 3 | 30% | none | no | 27×26×34 | 5 | in use |  |
| `lock_key_h20.stl` | 1 | PETG | 0.12 | 3 | 15% | none | 4 mm | 5×21×10 | 0 | in use | three heights: print all, keep the one that snaps in firmly (author: h20) |
| `lock_key_h25.stl` | 1 | PETG | 0.12 | 3 | 15% | none | 4 mm | 5×21×10 | 0 | in use |  |
| `lock_key_h30.stl` | 1 | PETG | 0.12 | 3 | 15% | none | 4 mm | 5×21×10 | 0 | in use |  |
| `pinion_z38_nema17p.stl` | 1 | PETG-GF | 0.16 | 6 | 30% | none | 4 mm | 40×40×27 | 40 | confirm | 6 walls; tapered press bore (print the taper coupon first) |
| `coupon_pinion_bore_taper.stl` (optional) | 1 | PETG-GF | 0.16 | 6 | 30% | none | no | 60×16×16 | 12 | tool |  |
| `coupon_m48_thread_035.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 53×53×6 | 3 | tool |  |
| `coupon_m48_thread_040.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 53×53×6 | 3 | tool |  |
| `coupon_m48_thread_045.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 53×53×6 | 3 | tool |  |
| `drag_rig_sleeve_b38p49.stl` (optional) | 1 | PETG | 0.16 | 3 | 25% | none | no | 76×76×51 | 28 | tool |  |
| `drag_rig_plunger_sq10.stl` (optional) | 1 | PETG | 0.16 | 3 | 25% | none | no | 50×50×44 | 26 | tool |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `01A_stator_drawtube.3mf` | 2 | PETG | 129×65 |  |
| `01B_nut_ring_insert.3mf` | 3 | PLA+ | 204×74 |  |
| `01C_motor_frame_arm_lockkeys.3mf` | 5 | PETG | 197×83 |  |
| `01D_pinion.3mf` | 1 | PETG-GF | 40×40 |  |
| `01T_tuning_coupons.3mf` | 6 | PETG | 201×135 | optional |

Painted supports on the drawtube (kept in the `3mf_orca` plate): the thumbscrew-slot ceilings, the catch-screw insert
holes, the inner 45° cone and outer fillet, and the flange ledge on the snap-ring side. In other slicers: tree
supports, "critical regions only", or enforcers on those faces.

## Hardware

| Item | Qty | Notes |
|---|---|---|
| NEMA 17 pancake, StepperOnline **17HS08-1004S** | 1 | 1.8°, 1.0 A, Ø5 D-shaft, M3 on 31 mm, Ø22 pilot. The body must be ≤ ~21 mm tall to clear the tube below the plate (a 28 mm NEMA 14 collides) |
| M3×5 button head (ISO 7380) | 4 | Motor to frame. The motor holes are only 2.5 mm deep: **don't go longer** |
| M4 heat-set insert + M4×16 socket head | 1 + 1 | Frame clamp ear |
| M4 heat-set insert + M4 screw (≈ 8–10 mm) | 1 + 1 | Motor arm post |
| O-ring AS568-028 (34.65 × 1.78 mm, NBR) | 3 | Drawtube. Thicker sections (2.62 / 3.18) don't fit |
| M42F→M48M aluminium adapter, 5.0 mm tall | 1 | Threads into the drawtube crown; the camera (M42) screws into it |
| M3 heat-set insert + M3×8 set screw (flat or nylon tip) | 2 + 2 | Lock the adapter in the crown |
| M4 heat-set insert + M4 thumbscrew | 3 + 3 | Eyepiece insert |
| Brass split band, 7 mm tall, 0.7 mm (from a 1.25" eyepiece holder) | 1 | Eyepiece insert clamp band |
| Thin PTFE grease; silicone grease (thin film) | — | PTFE on the thread and flange pads; silicone on the O-rings only |
| Cable tie | 1 | Motor leads to the arm post |

Heat-set pockets were drawn M4 Ø5.6 × 6.0 and M3 Ø3.7 × 5.8 for the author's printer (`cad/measurements.json`,
`cad/lib/common.scad`). Print `cad/parts/insert_coupon.scad` if yours differ.

## Before you print: fit coupons

1. **Pinion taper coupon** (`coupon_pinion_bore_taper`): three hubs with the same blind 14.3 mm bore and 1 / 2 / 3
   notches. Pick the firmest that still seats by hand or a gentle vise press, then set `PIN27_PRESS_C` (and
   `PIN27_GUIDE_C` if the mouth rocks) in `cad/lib/focuser2.scad` and rebuild `f2_pinion27`. The author's pick:
   guide 0.20, press 0.12 (in PETG-GF; PLA+ prints about 0.1 looser).
2. **M48 crown-thread coupons** (`coupon_m48_thread_035/040/045`): pick the clearance at which your adapter threads in
   smoothly. The author used 0.40.
3. Optional **drag rig**: measures O-ring drag on a kitchen scale. Drag must hold the drawtube plus camera
   when the scope points up; if it's too low, increase the O-ring squeeze before adding springs.

## Measure your scope

- **Focuser boss:** 2.0 mm pitch, right-hand, OD 49.1 at the top and 50.4 at the base, 33 mm plain. The stator's boss
  thread was copied from a printed bushing that gripped this boss. If yours is loose or tight, print the boss-thread plug
  coupons (`cad/parts/f2_plug_coupon.scad`: 44.8 / 45.0 / 45.2) and adjust.
- **Stator bore:** 38.49 mm was chosen for O-ring squeeze (38.40 was tight, 38.58 loose).
- **Clearance below the motor plate:** checked on one scope; the NEMA 17 pancake leaves ≈ 2.9 mm to the shroud collar.
  Check yours before drilling into anything. **Don't cut the boss.**

## Assembly

1. Print and pick the coupons (above).
2. Press the heat-sets: frame ear (M4), arm post (M4), drawtube bosses (2× M3), eyepiece insert (3× M4).
3. Thread the stator onto the boss, **hand-snug only** (printed threads split if over-tightened).
4. Thread the nut down from the top. Fit the O-rings on the drawtube and slide it into the nut pocket with its key rib in
   the stator slot. Snap ring: squeeze the tabs, slide it over the crown, push until it clicks. Push the lock key
   between the tabs.
5. Clamp the motor frame on the stator's plain band under the threaded collar, motor side away from the GTi arm (the
   author's is at 9 o'clock). Fit the arm.
6. Press the pinion onto the motor shaft, flat aligned, until the shaft bottoms in the blind bore. The pinion then sits
   **1.0 mm above the plate**. Much more than that means it isn't home. Remove it with a pry tool in that gap.
7. Motor up from below, pinion meshing as the pilot enters its recess; 4× M3×5 from the top; leads outboard; tie the
   leads to the arm post.
8. Screw the adapter into the crown until its top is 0.5–1.25 mm proud of the rim; lock it with the two set screws.
   Camera into the adapter, or the eyepiece insert into the adapter's M42.
9. **Never plug or unplug the motor while its driver is powered.**

## Driving it

Any focus controller that drives a bipolar NEMA 17 works. Settings that matter:
- 200 full steps/rev, 1.0556 mm per motor turn (≈ 5.28 µm per full step).
- Run current ≤ 0.7 A RMS (start at 300 mA). **Hold current 0**: the thread self-locks.
- Finish every move in one direction (inward) with an overshoot larger than the thread's axial clearance
  (≈ 0.12 mm drawn; the author's default overshoot is 150 µm).
- Re-zero at a known stop after turning the nut by hand.

Module 02 is the author's controller; its firmware does all of the above.

## Status and known limits

- v2.7b is on the author's scope with the camera and driven by the module 02 controller.
- Still open on the author's build: an O-ring drag test at both tilts, the torque margin at 300 mA, measured lost
  motion (the 150 µm overshoot is a stand-in), and a long caliper move to confirm the mm-per-turn.
- The older hand knob and the z12 manual-drive kit **don't fit the v2.7 frame** (different centre distance), so they
  aren't included.
- PETG-GF teeth are mildly abrasive on the PLA+ nut: watch for wear (slow, low duty, not a blocker so far).

## Source

`cad/parts/`: `f2_stator`, `f2_nut`, `f2_snap_ring`, `f2_snap_lock`, `f2_drawtube25`, `f2_insert25`,
`f2_motor_frame27`, `f2_motor_arm27`, `f2_pinion27` (`-D MOTOR27="nema17p"`; `"nema14"` exists for a 35 mm NEMA 14
with a z30 pinion), coupons `f2_pinion27_taper_coupon`, `f2_thread_coupons25` (M48), `f2_coupon` (nut), `f2_plug_coupon` (boss thread), drag rig `f2_drag_sleeve`, `f2_drag_plunger`.
All geometry lives in `cad/lib/focuser2.scad`.
