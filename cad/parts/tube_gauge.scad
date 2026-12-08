// Tube OD gauge: three 60-degree arcs. The one that sits flush on the tube with no rock and no gap = tube OD.
// Feeds measurements.json -> ota.tube_od. 10-minute print.
// @variant gauge: -D dummy=0
include <../lib/params.scad>
include <../lib/common.scad>
dummy = 0;
ods = [P_ota_tube_od - 1.0, P_ota_tube_od, P_ota_tube_od + 1.0];
$fn = 360;
for (i = [0:2]) translate([0, i*14, 0]) {
    r = ods[i]/2;
    translate([0, -r*cos(30) + 2, 0]) difference() {
        linear_extrude(6) arc2d(r, r + 4, 60, 120, 1);
        translate([0, r + 2, 5.4]) label(str(ods[i]), 3.2, 1);
    }
}
