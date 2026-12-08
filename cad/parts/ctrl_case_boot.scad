// Handheld case pod-cable boot (2026-11-20): TPU 95A clamshell, split on the cable axis, in the U-notch in the case's
// bottom wall; the back cover holds it shut; zip tie or pod_boot_clip on the snout groove. Both halves print split
// face down, no supports.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
CBY = OY0 + (WALL - CB_L)/2;
translate([-12 - CB_X, 0, 0]) translate([0, -CBY, -CB_Z]) case_boot_half(true);
translate([12 - CB_X, 0, 0]) rotate([180, 0, 0]) translate([0, -CBY, -CB_Z]) case_boot_half(false);
