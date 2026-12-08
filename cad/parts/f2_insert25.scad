// Focuser v2.5 eyepiece insert: screws into the adapter's M42x0.75. PLA+. Print COLLAR TOP DOWN, no supports.
// @variant default:
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate([180, 0, 0]) translate([0, 0, -(SEAT25 + EP25_X)]) eyepiece_insert25(0);
