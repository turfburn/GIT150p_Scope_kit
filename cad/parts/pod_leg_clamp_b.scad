// Button pod leg clamp half B (M3 x 10 heads this side), PETG-GF. Prints standing on its open (lower) end.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
rotate([90, 0, 0]) translate([0, -CL_Y0, 0]) leg_clamp_b();
