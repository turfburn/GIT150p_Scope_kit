// Button pod cable clamp bar. Prints flat face down (groove up). 2x M2.5 socket-head cap screws, 6-10 long (x8 ideal), heads in the counterbores (11-22).
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([0, 0, CBL_Z + CLAMP_T]) rotate([180, 0, 0]) translate([0, 0, 0]) clamp_bar();
