# Credits

## Remixed design

**Module 05, snap-on tube shroud**: a remix of
[Sky Watcher Heritage/Virtuoso 150P Clip-On Shroud](https://www.printables.com/model/1569521) by
**Rabid Badger** (Printables @RabidBadger_397944), licensed **CC BY 4.0**. The remix keeps the original's fit,
panel layout, strut-hook positions and focuser cut-out, and changes how the parts join (integrated hooks,
overlapping light-tight seams, a telescoping lower tier). The build script reuses the original's focuser-half
geometry, and the shroud still needs the original's strut `stop.stl`. Thank you, Rabid Badger.

The focuser module's scope-body clearance model (inside `cad/lib/focuser2.scad`) was checked against the same
shroud package's focuser cut-out.

## Original work

Everything else (focuser, controller case, button pod, front shroud, mirror-cell vent, strut stops, cable clips,
power case, mounts, tube bands, firmware and tools) is original work by sdhotwn.

## Software libraries used by the firmware

See `firmware/platformio.ini` for exact versions. Each library keeps its own license.
- Arduino-ESP32 core (via the pioarduino platform)
- Arduino_GFX (display driver)
- LVGL (user interface)
- TMCStepper (TMC2209 UART configuration)
- FastAccelStepper (step generation)

## Hardware named in the guides

Product names (Sky-Watcher, Virtuoso GTi, Guition, Milwaukee M18, SVBONY, StepperOnline, BIGTREETECH) belong to
their owners. Nothing here is affiliated with or endorsed by them.
