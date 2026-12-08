// Button pod deck (switch plate + shrouds + glow windows), PETG-GF. Prints underside down, no supports.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([0, 0, -Z_W]) deck();
