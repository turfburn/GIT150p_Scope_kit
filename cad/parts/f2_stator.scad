// Focuser v2 stator. PETG (PLA+ for the winter fit-test). Print LIP DOWN: plug and cup grow upward, no supports.
// @variant default:
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate([180,0,0]) translate([0,0,-LIP_T]) stator();
