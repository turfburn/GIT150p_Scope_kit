# Virtuoso GTi 150P scope kit

A motorized geared focuser, its handheld touch controller, and a set of 3D-printed accessories for the
**Sky-Watcher Virtuoso GTi 150P** (150 mm f/5 Newtonian on the GTi collapsible tube). Everything here was designed,
printed and used on one scope. Take the whole thing or just the one part you want: every module stands on its own
folder with its own STL files, print plates and guide.

![The kit on the author's Virtuoso GTi 150P: controller and button pod on the table, tube bands with the guide scope, focuser at the top](docs/images/photo_full_setup.jpg)

## Pick what you need

| Module | What it is | Needs | Status |
|---|---|---|---|
| [01 Focuser](modules/01_focuser/) | Wrap-around geared focuser that replaces the stock helical focuser. 15 mm travel, O-ring damped drawtube, z72 ring gear driven directly by a NEMA 17 pancake stepper (≈ 5.3 µm per full step) | NEMA 17 pancake motor, 3 O-rings, M3/M4 screws, heat-set inserts. Any stepper focus controller can drive it | in use |
| [02 Controller case](modules/02_controller_case/) | Handheld case for a 4.3" ESP32-S3 touch panel (Guition JC4827W543), TMC2209 driver, 2S battery, slide-on mount | Electronics in [docs/ELECTRONICS.md](docs/ELECTRONICS.md); firmware in [firmware/](firmware/) | in use |
| [03 Button pod](modules/03_button_pod/) | Tripod-leg button pod with glow-in-the-dark keycaps for slewing and focusing without the screen | MCP23017 I2C board, switches, cable; works with the controller | in use |
| [04 Front shroud](modules/04_front_shroud/) | Stray-light shroud / dew shield for the top ring (200 or 150 mm), snap cap, snap-on Bahtinov mask | TPU tab sleeves (printed) | 200 mm shroud + cap in use; 150 and Bahtinov untested |
| [05 Tube shroud (remix)](modules/05_tube_shroud_remix/) | Light-tight snap-on shroud for the open truss section. Remix of Rabid Badger's design | Strut stops from the original model | in use |
| [06 Mirror-cell vent](modules/06_mirror_cell_vent/) | Light-tight but breathing cover for the mirror cell (gyroid baffle layers) | Slicer that supports modifiers | in use |
| [07 Strut stops + clips](modules/07_strut_stops_clips/) | Strut stop pair that sets the collapsed strut length so camera and eyepieces share one position; a cord-ring version and strut cable clips | — | in use (cord-ring version untested) |
| [08 Power and mounts](modules/08_power_mounts/) | Case that puts an M18-to-12 V adapter in the GTi's AA battery pocket so a Milwaukee M18 pack powers the mount; SV241 power box mount; velcro strap loop on the lower tube band | A "MIL18TO12" adapter; module 09 bands | earlier revision in use; this revision untested |
| [09 Tube bands](modules/09_tube_bands/) | Two-piece printed tube band with bosses and dovetail shoes for a guide scope and accessories | M4 screws | in use |

Status words: **in use** = on the author's scope now; **printed** = printed and fitted, still being judged;
**untested** = designed, not printed yet; **tool** = coupon or test print used while tuning;
**confirm** = printed by the author, result not yet written down.

<table>
<tr><td align="center"><a href="modules/01_focuser/"><img src="modules/01_focuser/images/00_overview.png" width="260" alt="Geared focuser v2.7b (direct-drive NEMA 17 pancake)"></a><br>Geared focuser v2.7b (direct-drive NEMA 17 pancake)</td><td align="center"><a href="modules/02_controller_case/"><img src="modules/02_controller_case/images/00_overview.png" width="260" alt="Handheld controller case (Guition JC4827W543 4.3" + TMC2209)"></a><br>Handheld controller case (Guition JC4827W543 4.3" + TMC2209)</td><td align="center"><a href="modules/03_button_pod/"><img src="modules/03_button_pod/images/00_overview.png" width="260" alt="Tripod-leg button pod (glow keycaps, I2C)"></a><br>Tripod-leg button pod (glow keycaps, I2C)</td></tr>
<tr><td align="center"><a href="modules/04_front_shroud/"><img src="modules/04_front_shroud/images/00_overview.png" width="260" alt="Front light shroud / dew shield, snap cap and snap-on Bahtinov mask"></a><br>Front light shroud / dew shield, snap cap and snap-on Bahtinov mask</td><td align="center"><a href="modules/05_tube_shroud_remix/"><img src="modules/05_tube_shroud_remix/images/00_overview.png" width="260" alt="Snap-on light-tight tube shroud (remix of Rabid Badger, Printables 1569521)"></a><br>Snap-on light-tight tube shroud (remix of Rabid Badger, Printables 1569521)</td><td align="center"><a href="modules/06_mirror_cell_vent/"><img src="modules/06_mirror_cell_vent/images/00_overview.png" width="260" alt="Mirror-cell vent cover (gyroid light baffle, snap-in discs)"></a><br>Mirror-cell vent cover (gyroid light baffle, snap-in discs)</td></tr>
<tr><td align="center"><a href="modules/07_strut_stops_clips/"><img src="modules/07_strut_stops_clips/images/00_overview.png" width="260" alt="Strut stop pair with cord rings + strut cable clips"></a><br>Strut stop pair with cord rings + strut cable clips</td><td align="center"><a href="modules/08_power_mounts/"><img src="modules/08_power_mounts/images/00_overview.png" width="260" alt="Mount-base power: M18 pack case (AA pocket), SV241 mount, band strap loop"></a><br>Mount-base power: M18 pack case (AA pocket), SV241 mount, band strap loop</td><td align="center"><a href="modules/09_tube_bands/"><img src="modules/09_tube_bands/images/00_overview.png" width="260" alt="Tube bands and dovetail shoes (guide scope / accessory mounting)"></a><br>Tube bands and dovetail shoes (guide scope / accessory mounting)</td></tr>
</table>

## What's in each module folder

| Folder | Contents | Use it when |
|---|---|---|
| `stl/` | One STL per unique part, already in print orientation, sitting on z = 0 | You want single parts, or your slicer prefers STL |
| `3mf/` | Plain 3MF plates (geometry only), packed for a 220 × 220 mm bed | Any slicer: PrusaSlicer, Cura, OrcaSlicer, Bambu Studio, Elegoo Slicer |
| `3mf_orca/` | The same plates with per-part walls, infill, supports, painted support regions and modifier volumes | OrcaSlicer, Bambu Studio, Elegoo Slicer and other Orca forks. They load "geometry only" with your own printer and filament profiles, and keep the per-part settings |
| `images/` | Renders and previews | Reference while assembling |
| `README.md` | Print table, hardware, assembly, fit notes | Always read this first |

The print table in each guide lists layer height, walls, infill, supports and brim per part. Those are the settings
the author printed with. Parts not listed with a value used 0.16 mm layers and 3 walls.

## Printer, fit and tolerance

- Designed and printed on a 0.4 mm nozzle at 0.16 mm layers (0.12 for threads and gear teeth), mostly PETG,
  PETG-GF and PLA+.
- Press fits, threads and snaps were tuned on one printer. Yours will differ by a tenth or two. Where a fit matters,
  the module includes a **coupon** (a small test print) and the guide says which value to change in the CAD.
- Several parts were sized from the author's caliper readings of the original scope. The focuser guide lists what to measure
  on yours before printing.

## Rebuilding or changing parts

The OpenSCAD sources are in [cad/](cad/). Every dimension lives in `cad/measurements.json`; parts read it through a
generated `lib/params.scad`. See [cad/README.md](cad/README.md). The firmware (PlatformIO, ESP32-S3) is in
[firmware/](firmware/) with build notes in [docs/FIRMWARE.md](docs/FIRMWARE.md).

## For AI assistants

Read [AGENTS.md](AGENTS.md) first. It describes the layout, units and frames, the build commands and the rules
that keep parts consistent.

## Credits and license

- Module 05 is a remix of [Sky Watcher Heritage/Virtuoso 150P Clip-On Shroud](https://www.printables.com/model/1569521)
  by Rabid Badger (CC BY 4.0). See [CREDITS.md](CREDITS.md).
- Everything else: original work by sdhotwn.
- Designs (STL, 3MF, SCAD): CC BY 4.0. Code (firmware, Python tools): MIT. See [LICENSE.md](LICENSE.md).

## Disclaimer

This is a hobby project shared as-is. Check every fit on your own scope before trusting a camera to it, and follow
the electronics safety notes: never plug or unplug a stepper motor while its driver is powered.
