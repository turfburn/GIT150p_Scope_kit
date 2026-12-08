// Button pod cable boot / strain relief (2026-11-20): TPU 95A CLAMSHELL, split on the cable axis, so it fits round
// the cable without threading the connector. Both halves print split face down, no supports.
// Fit: lower half into the end-wall U-notch, cable in its groove, upper half on top; the deck holds them shut. Outside,
// a zip tie (<= 2.5 wide) in the snout groove, or the PETG C-clip (pod_boot_clip). The PETG clamp bar inside takes
// the pull.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
BOOT_YM = Y_BOT + (WALL + BOOT_FT - BOOT_FT - BOOT_L)/2;   // middle of the boot along the cable
translate([-12, 0, 0]) translate([0, -BOOT_YM, -CBL_Z]) boot_half(true);                       // split face down already
translate([12, 0, 0]) rotate([180, 0, 0]) translate([0, -BOOT_YM, -CBL_Z]) boot_half(false);  // flipped: split face down
