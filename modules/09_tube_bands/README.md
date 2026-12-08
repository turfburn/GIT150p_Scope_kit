# 09 — Tube bands and dovetail shoes

A printed two-piece tube band for the GTi 150P tube with bosses (2× M4 heat-set inserts, 24 mm apart) for
accessories, and Synta/Vixen-style dovetail shoes. On the author's scope it carries the guide scope and the controller
box (module 02); the SV241 mount and strap loop (module 08) also use it.

## Pictures

![Printed tube bands with the guide scope on a dovetail shoe](images/photo_bands_guide_scope.jpg)

*Printed tube bands with the guide scope on a dovetail shoe*

![The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top](images/photo_full_setup.jpg)

*The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top*

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `tube_band_A_shifted_boss.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 222×100×45 | 127 | in use | upper half; boss moved for the guide scope |
| `tube_band_A.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 222×100×45 | 127 | printed |  |
| `tube_band_B.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 222×100×45 | 131 | in use |  |
| `dovetail_shoe_45.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 52×17×45 | 34 | in use |  |
| `dovetail_shoe_50.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 52×17×50 | 38 | printed |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `09A_band_upper.3mf` | 1 | PETG | 222×100 | needs a bed larger than 220 mm |
| `09B_band_upper_plain.3mf` | 1 | PETG | 222×100 | optional; needs a bed larger than 220 mm |
| `09C_band_lower.3mf` | 1 | PETG | 222×100 | needs a bed larger than 220 mm |
| `09D_shoes.3mf` | 2 | PETG | 110×17 |  |

The bands are 222 mm long: they need a bed of at least 225 mm, or a diagonal placement on a 220 bed. Print flat (as
oriented), no supports.

## Parts

- `tube_band_A_shifted_boss`: upper half. Its guide-scope boss is moved 7.7° (13.5 mm along the band) toward the clamp
  joint so the guide scope clears the sight line from the eyepiece. Use `tube_band_A` (optional) for the boss in the
  original position.
- `tube_band_B`: lower half with the screw-clamp ear. Module 08 has a version with a velcro strap loop.
- `dovetail_shoe_45`: shoe trimmed to the 45 mm band width (the one in use); `dovetail_shoe_50`: full-length shoe.

## Hardware

| Item | Qty | Notes |
|---|---|---|
| M4 screws + nuts for the clamp ear | 2 | Through the ear (length to suit your ear stack; not recorded) |
| M4 heat-set inserts | 2 per boss | For the shoes and accessory mounts |

Hinge hardware and any liner were not recorded. Band inner radius 91.3 mm against a measured tube OD of about
184.9 mm (string measurement).

## Status

On the author's scope (carries the controller box and guide scope).

## Source

These parts have **no SCAD source**: they were modelled outside this toolkit and the STLs are the source. The band
STLs were cleaned on export (zero-volume sliver faces removed).
