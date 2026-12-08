// Focuser v2.5 drawtube: crown with a printed M48x0.75 internal thread for the M42F->M48M adapter. PETG.
// Print CROWN DOWN (rim on the bed), painted tree supports on the 45-deg cone, outer fillet and flange ledge.
// Lock the adapter with 2x M3x8 set screws (flat or nylon tip) in M3 heat-set inserts (hole 4.0 x 5.8) in the two bosses.
// @variant default:
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate([180, 0, 0]) translate([0, 0, -RIM25]) drawtube25(0);
