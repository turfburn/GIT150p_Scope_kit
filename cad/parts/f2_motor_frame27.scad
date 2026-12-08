// Focuser v2.7 motor frame BASE for a NEMA motor. Print UPSIDE DOWN (plate/collar top on the bed), no supports.
// Clamp ears as v2.6 (M4 heat-set + M4x16). Motor: pilot into the recess, 4x M3x5 button heads (ISO 7380) from the top.
// @variant nema14:  -D MOTOR27="nema14"
// @variant nema17p: -D MOTOR27="nema17p"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate([180,0,0]) translate([0,0,-PLATE_Z1]) motor_frame_base27();
