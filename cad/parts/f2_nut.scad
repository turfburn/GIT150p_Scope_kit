// Focuser v2 nut / gear (m1 z72). Flat on the bed, swivel pocket up. No supports.
// @variant default:
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
translate([0,0,-NUT_Z0]) nut(0);
