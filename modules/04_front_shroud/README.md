# 04 — Front light shroud, snap cap and snap-on Bahtinov mask

A dew-shield style shroud that plugs into the GTi 150P's **top ring**. It stops street-light flare: lamp light
entering the tube mouth lands on the inside wall opposite the focuser, which the camera sees. A flared sleeve keeps
that wall dark for lamps more than about 43° off axis (200 mm version) or about 50° (150 mm). Two 45° baffles inside
catch grazing light. A snap cap closes the front so the shroud can stay on, and a snap-on Bahtinov mask uses the same
snap.

## How it attaches

Six plug tabs (every 60°) drop into the top ring, each wearing a printed TPU sleeve. The flat base sits on the rim face
and sets the depth. Each tab has a V-groove that the sleeve's inner ridge clicks into, so the shroud holds without
tools.

## Pictures

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `front_shroud_200mm.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 219×219×210 | 266 | in use | matte black; wide end down |
| `front_shroud_150mm.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 192×192×160 | 203 | untested | shorter option if the 200 hits your finder |
| `snap_cap_200.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 229×223×10 | 98 | printed |  |
| `snap_cap_150.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 202×196×10 | 77 | untested |  |
| `snap_bahtinov_200.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 229×223×11 | 139 | untested |  |
| `snap_bahtinov_150.stl` | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 202×196×11 | 101 | untested |  |
| `tab_sleeve_rib5.stl` | 6 | TPU | 0.16 | 3 | 15% | none | no | 9×28×10 | 9 | in use |  |
| `fit_ring_shroud_base.stl` (optional) | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 183×183×25 | 57 | tool |  |
| `fit_ring_cap_200.stl` (optional) | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 229×223×10 | 29 | tool |  |
| `fit_ring_cap_150.stl` (optional) | 1 | PETG-GF | 0.16 | 3 | 15% | none | 4 mm | 202×196×10 | 25 | tool |  |
| `tab_sleeve_rib3_test.stl` (optional) | 1 | TPU | 0.16 | 3 | 15% | none | no | 9×28×10 | 1 | tool |  |
| `tab_sleeve_rib7_test.stl` (optional) | 1 | TPU | 0.16 | 3 | 15% | none | no | 9×28×10 | 2 | tool |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `04A_shroud_200.3mf` | 1 | PETG-GF | 219×219 | needs a bed larger than 220 mm |
| `04B_shroud_150.3mf` | 1 | PETG-GF | 192×192 |  |
| `04C_caps_1.3mf` | 1 | PETG-GF | 229×223 | needs a bed larger than 220 mm |
| `04C_caps_2.3mf` | 1 | PETG-GF | 202×196 |  |
| `04D_bahtinov_1.3mf` | 1 | PETG-GF | 229×223 | needs a bed larger than 220 mm |
| `04D_bahtinov_2.3mf` | 1 | PETG-GF | 202×196 |  |
| `04E_tab_sleeves_TPU.3mf` | 6 | TPU | 197×9 |  |
| `04T_fit_rings_1.3mf` | 1 | PETG-GF | 229×223 | optional; needs a bed larger than 220 mm |
| `04T_fit_rings_2.3mf` | 1 | PETG-GF | 202×196 | optional |
| `04T_fit_rings_3.3mf` | 3 | PETG-GF | 183×198 | optional |

Print the shroud wide (front) end down, tabs up, no supports, with a brim. Matte black PETG-GF reflects least. The
closed air pocket under the base can show up as a second "body" in some slicers: that's expected.

## Hardware

None. Optional: black gaffer tape over any seam that leaks light.

## Assembly

1. Print the **fit ring** first and try it in your top ring.
2. Print six TPU sleeves; slide one onto each tab, ridge into the V-groove.
3. Push the shroud's tabs into the top ring until the base sits on the rim.
4. Cap or Bahtinov: push the skirt over the shroud's front bead and work it round; pull off by the tab.

## Measure your scope

- **Top-ring inside diameter ≈ 170 mm is inferred**, not calipered. The tab radius (79–83) and sleeve were copied
  from a mask that fits the author's ring. Print the fit ring before the full shroud.
- Cap clearances (skirt 0.40, plug 0.50, catch 0.6) were tuned on the author's PETG-GF print. If the cap is tight,
  caliper the bead and mouth and adjust in `front_shroud_cap.scad`.
- The 200 mm shroud may hit a finder or guide scope; that's why the 150 mm version exists.
- With the shroud on, a separate plug-in Bahtinov mask no longer fits the scope (the flare is too wide). Use the snap-on
  Bahtinov instead.

## Status

- 200 mm shroud with the tab catch and rib-5 sleeves: **in use** ("worked great" in a street-light test).
- Snap cap r3: printed and working.
- 150 mm shroud, its cap, and both snap-on Bahtinov masks: designed, **not printed yet**.

## Source

`cad/parts/front_shroud.scad` (shroud / fit ring / shroud150), `cad/parts/front_shroud_cap.scad` (cap, fit ring,
mask = Bahtinov, and the 150 variants), `cad/parts/shroud_tab_sleeve.scad` (rib3 / rib5 / rib7). The Bahtinov slot
pattern is taken from `cad/reference_stl/bahtinov_mask.STL`.
