# 05 — Light-tight snap-on tube shroud (remix)

**Remix of [Sky Watcher Heritage/Virtuoso 150P Clip-On Shroud](https://www.printables.com/model/1569521) by
Rabid Badger (@RabidBadger_397944), licensed CC BY 4.0.** Thanks to Rabid Badger for the original design. This remix
keeps its fit, panel layout, strut-hook positions and focuser cut-out, and changes how the parts join.

Covers the open strut section of the Virtuoso GTi 150P (the Heritage 150P uses the same collapsible tube; untested
there). The full original write-up, images, photos and build scripts are in
[original_package/](original_package/README.md).

## What's different from the original

- No separate clips and no screws: the strut hooks are printed as part of each panel; each half clicks onto both struts.
- Light-tight seams: vertical seams overlap 10 mm (lip over a recessed edge), swapping sides halfway up each tier.
- Light-tight tier joint: lower and upper tiers overlap with a 5 mm step.
- Stronger hooks: 32 mm tall (original clips 20 mm), rounded inside corners, tapered lead-ins.
- Identical halves: both halves of a tier are the same part rotated 180°.
- Optional telescoping lower tier that slides inside the upper tier, so the shroud stays overlapped from 9 mm shorter
  to 15 mm longer strut settings.

## Pictures

![The remixed shroud on the strut section](images/photo_tube_shroud.jpg)

*The remixed shroud on the strut section*

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `lower_half.stl` | 2 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×100×141 | 256 | in use |  |
| `upper_half_plain.stl` | 1 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×100×136 | 123 | in use |  |
| `upper_half_focuser.stl` | 1 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×106×146 | 114 | in use |  |
| `lower_half_telescoping.stl` (optional) | 2 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×100×166 | 301 | in use | replaces lower_half when strut length changes |
| `upper_half_plain_no_cut_m58.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×100×134 | 121 | in use |  |
| `upper_half_focuser_no_cut_m58.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | 4 mm | 226×106×144 | 112 | in use |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `05A_lower_tier_1.3mf` | 1 | PETG | 226×100 | needs a bed larger than 220 mm |
| `05A_lower_tier_2.3mf` | 1 | PETG | 226×100 | needs a bed larger than 220 mm |
| `05B_upper_tier_1.3mf` | 1 | PETG | 226×100 | needs a bed larger than 220 mm |
| `05B_upper_tier_2.3mf` | 1 | PETG | 226×106 | needs a bed larger than 220 mm |
| `05C_lower_telescoping_1.3mf` | 1 | PETG | 226×100 | optional; needs a bed larger than 220 mm |
| `05C_lower_telescoping_2.3mf` | 1 | PETG | 226×100 | optional; needs a bed larger than 220 mm |
| `05D_upper_no_cut_m58_1.3mf` | 1 | PETG | 226×100 | optional; needs a bed larger than 220 mm |
| `05D_upper_no_cut_m58_2.3mf` | 1 | PETG | 226×106 | optional; needs a bed larger than 220 mm |

PETG or PETG-GF (the hooks flex every install). Upright, exactly as oriented, no supports, brim recommended,
0.2 mm layers, 3+ walls. About 115–125 g of PETG per half. Printing the two lower halves first is a cheap fit test.

## You also need

The **strut stop** (`stop.stl`) from [the original model](https://www.printables.com/model/1569521): it snaps onto
each strut under the lower tier so the shroud can't slide down.

## Assembly

1. Snap a stop onto each strut where you want the bottom of the shroud.
2. Lower tier: hook one half onto both struts by pushing it sideways until the hooks click on; push the second half in
   from the other side (its recessed edges slide under the first half's lips).
3. Upper tier: the same, directly on top; its 5 mm step sits over the lower tier.
4. Telescoping version: the lower tier rests on the stop and slides up into the upper tier when the struts shorten.

## Fit notes

- Designed for the 15 mm struts on opposite sides of the GTi 150P tube.
- Telescoping sleeve: two thin rings run 0.15 mm from the upper tier's inside wall to block light. If it drags, sand the
  rings lightly.
- `no_cut_m58` upper halves match the original's "no cut / M58" variants (2.5 mm shorter upper tier).
- Source: Python + manifold3d scripts in `original_package/source/`. `build_shroud.py` needs the original model's
  focuser STL, because it reuses that geometry directly.

## License

CC BY 4.0, the same license as the original. Credit both Rabid Badger (original, Printables 1569521) and sdhotwn
(remix).
