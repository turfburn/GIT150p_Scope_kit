# 06 — Mirror-cell vent cover

A back cover for the GTi 150P mirror cell that blocks light but still lets the mirror breathe and cool. Light has to
get through three 5 mm gyroid layers turned 0°, 30° and 60° against each other, with 1 mm air gaps between them (a ray
model puts the leak at ≤ 0.2 % at any angle). The frame snaps into the cell's back ring between the collimation-knob
pairs; two discs snap into the frame.

## Pictures

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `vent_frame_layerA.stl` | 1 | PETG-GF | 0.16 | 3 | 100% gyroid | none | 5 mm | 132×135×17 | 132 | in use | needs the gyroid modifier (STL supplied); modifier `vent_frame_layerA__MODIFIER_vent_gyroid_20.stl` (sparse_infill_density 20%, sparse_infill_pattern gyroid, wall_loops 0, top_shell_layers 0, bottom_shell_layers 0, ensure_vertical_shell_thickness none) |
| `vent_disc_B_30deg.stl` | 1 | PETG-GF | 0.16 | 3 | 100% gyroid | none | 5 mm | 104×105×6 | 57 | in use | needs the gyroid modifier; modifier `vent_disc_B_30deg__MODIFIER_vent_gyroid_20.stl` (sparse_infill_density 20%, sparse_infill_pattern gyroid, wall_loops 0, top_shell_layers 0, bottom_shell_layers 0, ensure_vertical_shell_thickness none) |
| `vent_disc_C_60deg.stl` | 1 | PETG-GF | 0.16 | 3 | 100% gyroid | none | 5 mm | 105×104×6 | 57 | in use | needs the gyroid modifier; modifier `vent_disc_C_60deg__MODIFIER_vent_gyroid_20.stl` (sparse_infill_density 20%, sparse_infill_pattern gyroid, wall_loops 0, top_shell_layers 0, bottom_shell_layers 0, ensure_vertical_shell_thickness none) |
| `fit_ring_vent.stl` (optional) | 1 | PETG-GF | 0.16 | 3 | 100% gyroid | none | 5 mm | 132×135×12 | 14 | tool |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `06A_frame.3mf` | 1 | PETG-GF | 135×132 |  |
| `06B_discs_1.3mf` | 1 | PETG-GF | 105×104 |  |
| `06B_discs_2.3mf` | 1 | PETG-GF | 105×104 |  |
| `06T_fit_ring.3mf` | 1 | PETG-GF | 135×132 | optional |

## The modifier is essential

Every part is modelled **solid**. The vent is made by the slicer: a modifier volume over the vent area sets
**sparse infill 20 % gyroid, 0 walls, 0 top layers, 0 bottom layers** (OrcaSlicer also: "ensure vertical shell
thickness" off). Outside the modifier the part is 100 % solid.

- `3mf_orca/` plates already carry the modifiers: open and slice.
- Other slicers: load `<part>.stl`, then add `<part>__MODIFIER_vent_gyroid_20.stl` as a **modifier** (same origin) and
  set the values above. Check the preview: bare gyroid on both faces of each vent, no walls or skins, and the patterns
  of discs B and C turned against each other.
- The 30° / 60° turn is baked into the disc meshes, because slicers lay gyroid on their own axes. Don't rotate the discs
  on the bed, or the layers line up and leak.

## Assembly

1. Print the **fit ring** first and push it into the cell's back ring.
2. Snap disc B into the frame bore (key into the rib, resting on the seat ring), then disc C onto B.
3. Push the frame's skirt into the back ring between the collimation-knob pairs until the clips' ramps catch the ring's
   far face and pull the lip down.

## Measure your scope

- Cell back ring: ID 130.5 mm, thickness 6.16–6.2 mm on the author's scope. The clip ramps hold far faces 5.77–6.63 mm
  deep.
- Skirt clearance 0.30 (0.10 was much too tight) and bump 0.8 were tuned on the author's printer; disc clearance 0.25
  is a stand-in.

## Status

In use: r6 printed and installed, "all good".

## Credits

The knob-pair and clip angles (0 / 120 / 240° and 60 / 180 / 300°) follow the GTi 150P's collimation-knob layout, as
on TinManOZ's mirror-cell cover (Thingiverse 6785140).

## Source

`cad/parts/mirror_cell_vent.scad`: variants `part` (frame), `vent` (frame modifier), `fit`, `disc_b`, `disc_c`,
`disc_vent` (disc modifier). The `vent` / `disc_vent` variants are export-only: never print them.
