# AGENTS.md — guide for AI assistants (and humans who like the short version)

This repository is a set of independent 3D-print modules plus firmware for a motorized focuser on a Sky-Watcher
Virtuoso GTi 150P. Read this file, then the README.md of the module you are working on.

## Layout

```
README.md                 overview + module table (start here)
AGENTS.md                 this file
CREDITS.md, LICENSE.md
docs/                     ELECTRONICS.md (wiring, power, safety), FIRMWARE.md (build, flash, settings), PRINTING.md
modules/NN_name/          one module = one folder; nothing in a module depends on another module's files
  README.md               purpose, print table, hardware, assembly, fit notes, status
  stl/                    one STL per unique part, print orientation, on z = 0, XY-centred
                          <part>__MODIFIER_<name>.stl = slicer modifier volume (same origin as <part>.stl)
                          <part>__COLOUR2_<name>.stl  = second-colour body of a two-colour part (same origin)
  3mf/                    plain 3MF plates (core spec, geometry only), packed for a 220 mm bed
  3mf_orca/               same plates with per-object settings for OrcaSlicer / Bambu Studio / Elegoo Slicer
  images/                 renders
cad/                      OpenSCAD sources for every original part (see cad/README.md)
  measurements.json       the single source of dimensions (value, unit, status, source)
  lib/params.scad         GENERATED from measurements.json by tools/build.py; never edit by hand
  lib/*.scad              shared modules (focuser2.scad = focuser parts, ctrl_case.scad, pod.scad, common.scad)
  parts/*.scad            one printable part per file; `// @variant name: -D key=value` lines define variants
  tools/build.py          measurements.json -> params.scad -> OpenSCAD -> STL -> checks -> out/report.md
  reference_stl/          meshes some SCAD files import for fit or display
firmware/                 PlatformIO project for the ESP32-S3 controller (Arduino core 3.x via pioarduino)
```

## Units, frames, conventions

- Millimetres everywhere. Angles in degrees.
- Focuser: z along the optical axis, z = 0 at the focuser boss tip. Travel `t` in mm, t = 0 at the zero
  reference, increasing **outward**. Mechanical stops ≈ t −0.5 and t 16.6; soft limits 0 … 15.
- Focuser drive: nut thread 2.0 mm per turn, ring gear z72 (module 1), pinion z38 →
  2.0 × 38 / 72 = **1.0556 mm per motor turn**, ≈ 5.28 µm per full step (200 steps/rev), 0.33 µm per 1/16 microstep.
- The thread self-locks: the firmware runs **hold current 0** (driver off between moves), and every move finishes
  in the same (inward) direction to take up the thread clearance.
- Material names: PLA+, PETG, PETG-GF (glass-filled), TPU (95A). "PLA/PETG pairing": parts that slide or mesh
  against each other use one PLA+ and one PETG partner.
- Slicer keys in `3mf_orca` and in the print tables use OrcaSlicer names (`wall_loops`, `sparse_infill_density`,
  `enable_support`, `brim_type`, `layer_height`).

## Rules that keep the project consistent

1. **Don't invent measurements.** If a dimension isn't in `measurements.json` or a module guide, ask the user or
   mark it as a stand-in. `measurements.json` entries carry a `status` (measured / published / inferred / assumed /
   unknown); `build.py` flags parts that fell back to a default as DRAFT.
2. Change a dimension in `measurements.json` (or a part's top-of-file parameter), then rebuild with
   `python tools/build.py <part>`. Never hand-edit `lib/params.scad` or the STLs.
3. After a rebuild, check the report: watertight, fits the bed, and **one body** (a part that splits into two
   disconnected bodies can still be watertight).
4. Keep print orientation: parts are modelled in the orientation they print in.
5. Fits that were tuned with a coupon (pinion bore, M48 adapter thread, snaps) are printer-dependent. Tell the user
   to print the coupon before the real part.
6. Firmware safety: driver enable is **disabled at boot** and on any fault or low battery; coil current starts low
   (≈ 300 mA RMS) and is raised only with evidence; never connect or disconnect the motor while the driver is
   powered. Don't remove the low-battery cut-off.
7. Flashing a board is the user's decision. Building is always fine.

## Common tasks

| Task | How |
|---|---|
| Print a module | Open `modules/NN/3mf/*.3mf` (or `3mf_orca/` in an Orca-family slicer), follow the module README |
| Change a part | Edit `cad/measurements.json` or the part's parameters → `cd cad && python tools/build.py <part>` → STL in `cad/out/` |
| Find which SCAD makes an STL | Module README "Source" section; names map `<scad>__<variant>.stl` in `cad/out/` |
| Build firmware | `cd firmware && pio run` (see docs/FIRMWARE.md) |
| Flash firmware | `pio run -t upload` — only when the user asks |

## Dependencies

- OpenSCAD 2021.01 or newer; Python 3.10+ with `trimesh`, `numpy`, `shapely` for the tools.
- PlatformIO with the pioarduino platform for the firmware; libraries are listed in `firmware/platformio.ini`.
