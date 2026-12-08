// Button pod leg clamp half A (tapered dovetail rail + 4x M3 heat-set inserts), PETG-GF. Prints standing on its open (lower) end.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([0, 0, 0]) rotate([90, 0, 0]) translate([0, -CL_Y0, 0]) leg_clamp_a();
