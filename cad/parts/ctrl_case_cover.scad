// Controller case back cover. Prints outer face down, no supports. PETG.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
translate([0, 0, Z_CO]) rotate([180, 0, 0]) case_cover();
