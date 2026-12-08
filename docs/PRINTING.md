# Printing notes (all modules)

## Which file to open

| You use | Open | Notes |
|---|---|---|
| OrcaSlicer, Bambu Studio, Elegoo Slicer, other Orca forks | `3mf_orca/*.3mf` | Says "loading geometry only" or similar: that's expected. Your printer and filament profiles stay; per-part walls, infill, supports, painted support regions and modifier volumes come along |
| PrusaSlicer, Cura, anything else | `3mf/*.3mf` or `stl/*.stl` | Geometry only. Apply the settings from the module's print table yourself |

Plates are packed for a 220 × 220 mm bed. Parts that are bigger than that (the tube bands, the shrouds) have their
own plate and are marked in the table. On a smaller bed, try rotating the part diagonally.

## Baseline the author printed with

- 0.4 mm nozzle, 0.42 mm line width.
- 0.16 mm layers; **0.12 mm** for threads (2 mm pitch boss thread, M48 crown thread) and gear teeth.
- 3 walls, 3 top / 3 bottom layers unless the table says otherwise.
- Elephant-foot compensation 0.15 mm on parts whose bottom face is a datum or a thread start.
- The author's base infill was 5 % gyroid; parts that carry load were raised to 20–30 % (listed). If you are unsure,
  15–20 % is a safe default for anything not listed.

## Materials

| Material | Used for | Why |
|---|---|---|
| PETG | Most structural parts | Tougher than PLA in the cold, flexes instead of cracking at snaps |
| PETG-GF | Pinion, pod body, shrouds | Stiffer, less creep, matte finish (shrouds: less reflection) |
| PLA+ | Nut, snap ring, eyepiece insert, strut stops | Parts that slide on PETG partners: a PLA/PETG pair runs smoother than PETG on PETG |
| TPU 95A | Cable boots, tab sleeves, USB plug | Grip and seal |
| Glow PLA | Pod keycaps | Readable in the dark; icons inlaid in black (two colours) |

Matte black is worth it for anything near the light path (shrouds, vent cover).

## Supports

- Most parts print with **no supports**.
- Where the table says "tree, critical only" and "painted support regions kept in the Orca 3MF", the author painted
  support enforcers on specific overhangs (slot ceilings, insert holes, a ledge). The Orca 3MF keeps the paint. In
  other slicers, use tree supports limited to those regions (the module guide lists them) or enforcers.

## Modifiers and two-colour parts

- `<part>__MODIFIER_<name>.stl` is a modifier volume with the same origin as `<part>.stl`. Load the part, then add the
  file as a modifier (OrcaSlicer: right-click → Add modifier → Load; PrusaSlicer: right-click → Add modifier →
  Load…) and set the values listed in the table. The mirror-cell vent depends on this: without it the vent prints
  solid and doesn't breathe.
- `<part>__COLOUR2_<name>.stl` is the second colour of a two-colour part (pod keycap icons). Load both files
  together as one multi-part object and give the second part another filament.

## Fit coupons

Press fits, threads and snaps depend on your printer. Before the real part, print the coupon the module guide names
and pick the value that fits; then change it in `cad/` and rebuild (see cad/README.md). The coupons are in each
module's optional `T_*` plate.
