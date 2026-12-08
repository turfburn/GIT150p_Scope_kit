# Light-Tight Snap-On Shroud for Sky-Watcher Virtuoso GTi 150P (also fits Heritage 150P) – no clips, no screws

**Remix of [Sky Watcher Heritage/Virtuoso 150P Clip-On Shroud](https://www.printables.com/model/1569521) by Rabid Badger (@RabidBadger_397944), licensed CC BY 4.0.** Thanks to Rabid Badger for the original design. This remix keeps its fit, panel layout, strut-hook positions and focuser cut-out, and changes how the parts join.

Designed and test-fitted on a **Sky-Watcher Virtuoso GTi 150P**. The Heritage 150P uses the same collapsible tube, so it should fit too, but I haven't tested it on one.

## What's different from the original

- **No separate clips and no screws.** The strut hooks are printed as part of each panel, so each half clicks straight onto the two struts.
- **Light-tight seams.** The vertical seams overlap by 10 mm: one panel's lip covers the next panel's recessed edge, so light has no straight path through. Halfway up each tier the overlap swaps sides, matching how the hooks alternate.
- **Light-tight tier joint.** The lower and upper tiers overlap with a 5 mm step.
- **Stronger hooks.** They are 32 mm tall (the original clips were 20 mm). Every inside corner is rounded, the hook mouths have a tapered lead-in, and the hook is a slightly smaller fraction of the strut (14.8 mm bore, 13 mm mouth), so it flexes less each time you snap it on.
- **Identical halves.** Both halves of a tier are the same part, just rotated 180°.
- **Optional telescoping lower tier.** It slides inside the upper tier, so the shroud stays overlapped across a range of strut lengths. On my scope that covers 9 mm shorter (for camera focus) through 15 mm longer than the original length. It has been print-tested and fitted at both settings; photos show it at each.

## Photos

- **Cover:** camera setting, struts stopped at 21 mm (white stop clips visible), with the lower tier slid up inside the upper tier.
- **Side view:** visual setting with the struts extended; the shroud stays overlapped.
- **Close-up:** integrated hooks clicked onto a strut, and the telescoping lower tier inside the upper.

## Files

| File | Qty | Notes |
|---|---|---|
| `lower_half.stl` | 2 | Lower tier |
| `upper_half_plain_standard.stl` | 1 | Upper tier, plain half |
| `upper_half_focuser_standard.stl` | 1 | Upper tier, focuser half (original focuser cut-out) |
| `upper_half_plain_no_cut_m58.stl` / `upper_half_focuser_no_cut_m58.stl` | 1 + 1 | Use instead of the standard upper halves if you use the original's "no cut / M58" variants (2.5 mm shorter upper tier) |
| `plate_all4_standard.stl` / `plate_all4_no_cut_m58.stl` | 1 | All four halves nested on one 256 × 256 plate (226 × 223 mm, 146 mm tall) |
| `lower_half_telescoping.stl` | 2 | **Optional.** Replaces `lower_half.stl` when you change strut length between setups |
| `plate_lower_telescoping_x2.stl` | 1 | Both telescoping halves on one plate |

You also need the **stop** from the original model (`stop.stl`). It snaps onto each strut under the lower tier so the shroud can't slide down.

## Printing

- **Material:** PETG or PETG-GF recommended. The hooks flex every time you install them, and PETG handles that much better than PLA.
- **Orientation:** upright, exactly as the files are oriented. No supports.
- **Settings:** 0.2 mm layers, 3+ walls, brim recommended (the parts are tall and thin).
- **Plastic per half:** about 90–100 cm³ (roughly 115–125 g of PETG).
- One-plate printing works, but a failure costs the whole set. Printing the two lower halves first is a good way to test the fit.

## Assembly

1. Snap a stop onto each strut where you want the bottom of the shroud.
2. Lower tier: hook one half onto both struts by pushing it sideways until the hooks click on. Push the second half in from the other side. Its recessed edges slide under the first half's lips, which flex slightly and snap back.
3. Upper tier: do the same directly on top. Its 5 mm step sits over the lower tier.
4. Telescoping version: the lower tier rests on the stop or the tube, and its hooks slide along the struts. When you change strut length it slides up into the upper tier or back out.

## Fit notes

- **Struts:** designed for 15 mm struts on opposite sides of the tube, as on the Virtuoso GTi 150P.
- **Telescoping sleeve:** two thin rings around the sleeve run 0.15 mm from the upper tier's inside wall to block light. If the sleeve drags, sand the rings lightly.
- **Source:** the Python build scripts (manifold3d) are included. `build_shroud.py` needs the original model's focuser STL, because it reuses that geometry directly.

## Tags

Sky-Watcher, Virtuoso GTi 150P, Virtuoso GTi, Heritage 150P, 150P, light shroud, telescope, Dobsonian, astronomy, collapsible, snap-fit

## License

CC BY 4.0, the same license as the original. CC BY only requires attribution, so a different license would also be allowed. Credit for the original design: Rabid Badger, Printables model 1569521.
