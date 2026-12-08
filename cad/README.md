# cad/ — OpenSCAD sources

Every original printed part is generated from these files. One file holds every dimension (`measurements.json`);
parts read it through a generated `lib/params.scad`, so a new caliper reading changes every dependent part on the
next build. `lib/params.scad` is included pre-generated, so you can also open any `parts/*.scad` straight in
OpenSCAD without Python.

## Quick start

1. Install OpenSCAD 2021.01 or newer. For the build tool: Python 3.10+ and `pip install trimesh numpy shapely`.
2. If `openscad` isn't on your PATH, set `OPENSCAD` to the executable (Windows example:
   `set OPENSCAD=C:\Program Files\OpenSCAD\openscad.exe`).
3. From this folder:
   ```
   python tools/build.py f2_pinion27          # one part, all its variants
   python tools/build.py                      # everything (slow)
   python tools/build.py --no-png f2_stator   # skip preview images
   ```
4. STLs land in `out/` as `<part>__<variant>.stl`; read `out/report.md` (watertight, fits the bed, grams, and any
   DRAFT warnings).
5. Check the part is **one body** before printing: a watertight STL can still be two disconnected pieces.

## Changing a dimension

- Measured scope dimensions (boss thread, tube diameter, ring sizes...) are in `measurements.json`. Each entry has
  `value`, `unit`, `status` (measured / published / inferred / assumed / unknown) and `source`. Change `value`,
  set `status` to `measured`, rebuild.
- Fit values tuned with a coupon are top-of-file parameters in the part or in `lib/focuser2.scad`
  (for example `PIN27_GUIDE_C` / `PIN27_PRESS_C` for the pinion bore). The module guide says which one.
- Variants are declared at the top of each part: `// @variant name: -D key=value`. `build.py` builds them all.
- Don't edit `lib/params.scad` by hand; `build.py` rewrites it.

## Layout

| Path | What |
|---|---|
| `measurements.json` | All scope dimensions with status and source |
| `lib/params.scad` | Generated from measurements.json |
| `lib/common.scad` | Shared helpers: heat-set insert holes, screw holes, dovetail profile, labels, DRAFT flags |
| `lib/focuser2.scad` | Focuser layout and every focuser part module (stator, nut, drawtube, insert, motor frame/arm, pinion, knob, gauges) |
| `lib/ctrl_case.scad` | Controller case shell, cover, door, shoe, boots |
| `lib/pod.scad`, `lib/pod_caps.scad` | Button pod and keycaps |
| `parts/*.scad` | One printable part per file |
| `assemblies/focuser2_assembly.scad` | Focuser assembly view |
| `reference_stl/` | Meshes imported for fit or display (band half B for the strap loop ghost; the Bahtinov pattern) |
| `tools/build.py` | measurements.json → params.scad → OpenSCAD → STL → checks → report |
| `tools/inspect_mesh.py` | Measure an STL: bounding box and slices with fitted circle diameters |
| `tools/make_3mf.py` | Write OrcaSlicer-style project 3MFs with per-object settings and modifier parts |

## Which SCAD makes which module part

| Module | SCAD files |
|---|---|
| 01 Focuser | `f2_stator`, `f2_nut`, `f2_snap_ring`, `f2_snap_lock` (lock keys), `f2_drawtube25`, `f2_insert25`, `f2_motor_frame27`, `f2_motor_arm27`, `f2_pinion27` (all `-D MOTOR27="nema17p"`; `"nema14"` also supported), coupons `f2_pinion27_taper_coupon`, `f2_thread_coupons25` (M48 crown), `f2_coupon` (nut), `f2_plug_coupon` (boss thread), drag rig `f2_drag_sleeve` / `f2_drag_plunger` |
| 02 Controller case | `ctrl_case_shell`, `ctrl_case_cover`, `ctrl_case_door`, `ctrl_shoe` (shoe / cleat / coupon), `ctrl_case_boot`, `ctrl_motor_boot`, `ctrl_usb_plug` |
| 03 Button pod | `pod_tub`, `pod_deck`, `pod_leg_clamp_a`, `pod_leg_clamp_b`, `pod_knob`, `pod_keeper`, `pod_clamp`, `pod_pipes`, `pod_boot`, `pod_boot_clip`, `pod_reflector`, `pod_caps` |
| 04 Front shroud | `front_shroud` (200 / 150 / fit ring), `front_shroud_cap` (cap, fit ring, mask = snap-on Bahtinov), `shroud_tab_sleeve` |
| 05 Tube shroud remix | Python + manifold3d scripts in `modules/05_tube_shroud_remix/original_package/source/` |
| 06 Mirror-cell vent | `mirror_cell_vent` (part, vent modifier, fit ring, discs) |
| 07 Strut stops + clips | `strut_stop_pair` (`-D L=<length>`), `cable_clip` |
| 08 Power and mounts | `m18_power_case` (uses `m18_power_case_concept` and `gti_pocket_door_test`), `sv241_mount`, `band_B_strap` (the loop only; merged with `reference_stl/band_B.stl`) |
| 09 Tube bands | No SCAD source: the bands and shoes were modelled elsewhere; the STLs are the source |
| Gauges | `tube_gauge` (tube OD), `bar_gap_gauge` (dovetail gap), `insert_coupon` (heat-set insert hole size) |

## Known limits

- OpenSCAD 2021.01 is the floor (the parts use function literals and `is_undef`).
- PNG previews need OpenGL.
- The two-colour keycaps and the modifier-dependent vent need the slicer step described in `docs/PRINTING.md`.
