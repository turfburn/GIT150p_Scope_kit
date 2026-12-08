# 08 — Mount-base power and accessory mounts

Three independent parts for powering the GTi from a Milwaukee M18 pack and tidying the cables. All three are
optional and independent; the SV241 mount and the strap loop use the module 09 tube bands.

## Pictures

![M18 case in the GTi's AA battery pocket (the earlier revision r6d; this module ships r8)](images/photo_m18_in_aa_pocket.jpg)

*M18 case in the GTi's AA battery pocket (the earlier revision r6d; this module ships r8)*

![SV241 power box on its printed mount](images/photo_sv241_on_base.jpg)

*SV241 power box on its printed mount*

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

![M18 power case r8 (design render)](images/m18_case_r8.png)

*M18 power case r8 (design render)*

![SV241 shoe and cleat (design render)](images/sv241_mount.png)

*SV241 shoe and cleat (design render)*

![Strap loop on lower band half B (design render)](images/band_B_strap.png)

*Strap loop on lower band half B (design render)*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `m18_power_case_r8.stl` | 1 | PETG | 0.16 | 3 | 15% | tree, from bed only | no | 78×88×35 | 35 | untested | r6d is in use; r8 adds a stiffer catch and a 12 V lead slot |
| `sv241_shoe.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 41×50×11 | 20 | untested |  |
| `sv241_cleat.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 32×46×6 | 8 | untested |  |
| `tube_band_B_with_strap_loop.stl` | 1 | PETG | 0.16 | 3 | 15% | none | no | 222×100×45 | 135 | untested | replaces band_B; two overlapping bodies, the slicer merges them |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `08A_m18_case.3mf` | 1 | PETG | 88×78 |  |
| `08B_sv241_mount.3mf` | 2 | PETG | 102×41 |  |
| `08C_band_B_strap.3mf` | 1 | PETG | 222×100 | needs a bed larger than 220 mm |

## A. M18 power case (GTi AA battery pocket)

A one-piece case that clicks into the GTi's **AA battery pocket** on the back of the arm, like the stock battery door.
It holds the converter board of a third-party **"MIL18TO12"** M18-to-12 V adapter and uses that adapter's own M18
terminal shell as its cover, so an M18 pack slides on from outside and powers the mount through the AA lead. It's
reversible: pull the case and the AA holder goes back. Because the M18 pack rides on the base, which turns with the
mount, no power cable wraps.

**What you need:** a MIL18TO12 adapter (its terminal shell and converter PCB are reused; the rest of its housing
isn't), a compact M18 pack, a lead from the converter's 12 V output to the mount's internal AA connector, and an
inline fuse on any branch you add.

**Print:** one piece, door side up, tree supports from the bed only (under the door plate, shelves, hinge tips and catch
head). About 31 g, under 2 hours.

**Assembly:** board first (port end down, tilted, ports into the closed windows, far end onto the shelves, past the two
board catches). Then slide the terminal shell down its channel from the top until the side hooks click behind its leg.
Hook the case's hinge tabs into the pocket's bottom slots and press the top catch into the latch notch. To remove:
pack off, press the catch.

**This revision (r8):** a ribbed battery-door catch strip (about 10× stiffer sideways), a slot for the 12 V lead that
opens to the door side so an inline connector can pass, and the converter's USB ports left unused.

**Measure first:** pocket ≈ 61 × 70 mm, 33–35 mm deep; door recess 74.3 × 74.6; hinge slots 8.5 wide (author's
calipers). Several corner and slant values are stand-ins.

**Caution:** you are re-housing a commercial converter. Check its temperature in the closed pocket on a long session,
size wires and fuses for every load you hang on it, and never short the M18 terminals.

**Status:** an earlier revision (r6d) is **in use**; r8 is the reprint file, **not printed yet**.

## B. SV241 power box mount

A slide-on mount for an SVBONY SV241 (lite) power box: a shoe bolts to a tube-band boss, a cleat screws to the
SV241's own threaded holes, and a both-ends spring strip with bumps snaps it in place (no thumbscrew).

| Hardware | Qty | Notes |
|---|---|---|
| M4 socket head | 2 | Shoe into the band boss's M4 inserts (24 mm apart); about M4×8 |
| M4 socket head | 2 | Cleat into the SV241 (20 mm centres); length = 2 mm cleat + the box's thread depth |

Closed end of the shoe toward the mirror end. **Status: not printed yet**; the pull-out force is an estimate.

## C. Lower tube band with a velcro strap loop

Module 09's lower band half B with a 26 × 4 mm strap tunnel (for a strap under 25 mm wide) at 37° from the clamp ear,
mirroring the upper band's shifted guide-scope boss. Use it to strap the power-cable bundle to the tube. It replaces
`tube_band_B` from module 09.

The STL holds two overlapping bodies (the original band and the loop); slicers merge them. Printed flat like the
original band, no supports. **Status: not printed yet.**

## Source

`cad/parts/m18_power_case.scad` (uses `m18_power_case_concept.scad` and `gti_pocket_door_test.scad`; the latter is
also a printable fit test for your pocket's hinge tabs and catch), `cad/parts/sv241_mount.scad`,
`cad/parts/band_B_strap.scad` (loop only; merged with `cad/reference_stl/band_B.stl`).
