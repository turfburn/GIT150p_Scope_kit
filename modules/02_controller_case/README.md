# 02 — Handheld controller case

A handheld box for the focus controller: a Guition **JC4827W543** 4.3" ESP32-S3 touch panel, a TMC2209 driver on a
4 × 6 cm perfboard carrier, a 5 V buck and a 2S Li-ion pack. Only the motor cable and the button-pod cable leave
the box, through TPU boots. The box slides onto a dovetail shoe bolted to a tube-band boss (module 09) and locks
with a thumbscrew. The pack lives in a pocket behind a sliding door.

Electronics, wiring and safety: [docs/ELECTRONICS.md](../../docs/ELECTRONICS.md). Firmware:
[docs/FIRMWARE.md](../../docs/FIRMWARE.md).

## Pictures

![Controller on its focus page, with the button pod](images/photo_controller_and_pod.jpg)

*Controller on its focus page, with the button pod*

![The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top](images/photo_full_setup.jpg)

*The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top*

![Every printed part in this module](images/00_overview.png)

*Every printed part in this module, rendered from the shipped STLs. `images/` has one preview per STL.*

![Battery door open (design render)](images/ctrl_case_revC_door_open_iso.png)

*Battery door open (design render)*

![Case on its slide-on shoe (design render)](images/ctrl_case_revC2_on_shoe.png)

*Case on its slide-on shoe (design render)*

## Print table

| Part (STL) | Qty | Material | Layer | Walls | Infill | Supports | Brim | Size mm (X×Y×Z) | Solid g (max) | Status | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `case_front_shell.stl` | 1 | PETG | 0.16 | 4 | 20% | none | no | 132×82×39 | 57 | in use |  |
| `case_back_cover_C4.stl` | 1 | PETG | 0.16 | 4 | 20% | tree, critical only | no | 132×82×33 | 61 | confirm | supports only where painted (door recess, pocket floor); painted support regions kept in the Orca 3MF |
| `battery_door.stl` | 1 | PETG | 0.16 | 4 | 20% | none | no | 40×74×3 | 7 | in use |  |
| `mount_shoe.stl` | 1 | PETG | 0.16 | 4 | 20% | none | no | 50×50×11 | 27 | in use | bolts to a tube-band boss |
| `mount_cleat.stl` | 1 | PETG | 0.16 | 4 | 20% | none | no | 30×68×6 | 13 | in use | screws to the case back |
| `snout_clip.stl` | 3 | PETG | 0.16 | 3 | 15% | none | no | 11×12×2 | 0 | in use |  |
| `case_cable_boot.stl` | 2 | TPU | 0.16 | 3 | 25% | none | no | 40×28×8 | 6 | in use | one for the motor cable, one for the pod cable |
| `usb_port_plug.stl` | 1 | TPU | 0.16 | 3 | 25% | none | no | 16×17×3 | 1 | in use |  |
| `coupon_door_latch.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 16×60×4 | 1 | tool |  |
| `coupon_mount_slide.stl` (optional) | 1 | PETG | 0.16 | 3 | 15% | none | no | 50×42×11 | 11 | tool |  |

| Plate (`3mf/` and `3mf_orca/`) | Objects | Material | Footprint mm | Notes |
|---|---|---|---|---|
| `02A_front_shell.3mf` | 1 | PETG | 132×82 |  |
| `02B_back_cover.3mf` | 1 | PETG | 132×82 |  |
| `02C_door_mount_clips.3mf` | 6 | PETG | 204×67 |  |
| `02D_cable_boots_TPU.3mf` | 3 | TPU | 110×28 |  |
| `02T_latch_coupons.3mf` | 2 | PETG | 116×42 | optional |

Painted supports on the back cover (kept in the `3mf_orca` plate): only inside the door recess and under the battery
pocket floor (a ceiling as printed, reached from the bed through the pack opening). The author's support settings:
tree, top z-gap 0.3, xy-gap 0.6, 2 interface layers at 1.0 spacing.

## Hardware (case and mount)

| Item | Qty | Notes |
|---|---|---|
| M3×10 socket or button head + M3 heat-set inserts | 4 + 4 | Close the case through the cover tubes into the front bosses (×8 too short to hold, ×12 too long). Needs a driver ≥ 32 mm long for the Ø6.2 bores |
| M2.5×8 thread-forming (pan/button head) | 4 | Carrier board onto the cover's standoffs (drill the perf corner holes to 2.7) |
| M3×8 socket head + M3 heat-set inserts | 4 + 4 | Cleat onto the cover's outer face |
| M4×8 socket head | 2 | Shoe onto a band boss (M4 inserts, 24 mm apart) |
| M4 thumbscrew (≥ 16 mm) + M4 nut | 1 + 1 | Locks the box on the shoe; the nut sits in a wall slot. Length is a stand-in: about 11 mm of wall |
| M2.5 thread-forming screw | 1 | Power switch module onto its boss |
| 1.5–2 mm foam strip | — | Behind the display lip |
| Zip ties ≤ 2.5 mm, or the printed snout clips | 2–3 | Close the cable-boot snouts |

## Fit coupons

`coupon_door_latch` (door bump strips 0.4–0.7, labelled 4–7) and `coupon_mount_slide` (14 mm of shoe + 20 mm of
cleat). Print them first: the latch bump and the dovetail clearance are printer-dependent.

## Assembly

1. Build and check the carrier first (`docs/design/carrier_assembly.md`): bench-check the buck at 7.4 V in with a
   current limit, meter every gate, fit the TMC2209 with the supply off.
2. Heat-sets into the front shell's 4 bosses and the cover's 4 cleat pads.
3. Display (with the foam strip) into the front shell; carrier onto the cover's standoffs; switch on its boss.
4. Motor and pod cables through the TPU boot halves; the back cover holds the boots shut.
5. Close with 4× M3×10. Screw the cleat to the back with 4× M3×8.
6. Pack into the pocket; slide the door on from the USB edge until it clicks.
7. Bolt the shoe to a band boss with its closed end (arrows) toward the mirror end; slide the box down onto it; tighten
   the thumbscrew. The author's box sits on the front band boss, screen out, switch wall up.

## Measure / adapt

- The battery pocket was sized for a CyberBrick 2S 14500 pack (about 29 × 52 × 16 mm, not calipered). Check yours.
- Board look-alikes: make sure you have the **JC4827W543** (QSPI, 120 × 70.2 mm PCB). The ESP32-4827S043 is a
  different board and won't fit the same way.

## Status

- Box built and in daily use on the author's scope; firmware running.
- Back cover: rev C3 is in use; **C4** (roomier battery pocket, harness slot) is the file here (status: confirm).
  The door, shoe, cleat and clips are unchanged since C2.
- The plates' older rev B covers were exported mirrored and aren't included.

## Credits

The battery-door latch (dovetail rails with a bump-and-dimple catch) was modelled after the latch on the Bambu Lab
CyberBrick remote's battery door.

## Source

`cad/parts/`: `ctrl_case_shell`, `ctrl_case_cover`, `ctrl_case_door`, `ctrl_shoe` (shoe / cleat / coupon),
`ctrl_case_boot`, `ctrl_usb_plug` (`ctrl_motor_boot` is for the old GX12 hole). Geometry in `cad/lib/ctrl_case.scad`.
