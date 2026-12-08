// USB-C opening plug (2026-11-20), TPU 95A. Prints flange down (outer face on the bed), no supports. Pull the tab to flash.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
rotate([0, 90, 0]) translate([-OX1 - UP_FT, -USB_Y, -USB_Z]) usb_plug();
