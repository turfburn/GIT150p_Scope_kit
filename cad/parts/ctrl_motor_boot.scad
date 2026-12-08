// Handheld motor-cable boot (2026-11-20): TPU 95A clamshell for the existing GX12 hole in the left wall (2 halves, split
// face down) + the PETG inner C-clip (print it on a PETG plate: variant clip). No supports.
// @variant halves: -D which="halves"
// @variant clip:   -D which="clip"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
which = "halves";
MBX = OX0 - (MB_FT + CB_L - WALL - MB_IN)/2;   // middle of the boot along the cable
if (which == "halves") {
    translate([-12, 0, 0]) rotate([0, 0, 90]) translate([-MBX, -GX_Y, -GX_Z]) motor_boot_half(true);
    translate([12, 0, 0]) rotate([0, 0, 90]) rotate([180, 0, 0]) translate([-MBX, -GX_Y, -GX_Z]) motor_boot_half(false);
}
if (which == "clip") motor_boot_clip();
