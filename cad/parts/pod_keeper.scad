// Button pod module keeper (2026-11-20): holds the MCP23017 board on the tub's pins; the deck presses it down when the
// pod closes (no screws). PETG-GF. Prints upside down (post tops on the bed), no supports.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([0, 0, Z_W]) rotate([180, 0, 0]) mod_keeper();
