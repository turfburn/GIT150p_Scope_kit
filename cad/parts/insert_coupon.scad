// Heat-set insert calibration: M4 and M5 pockets at -0.2/0/+0.2 mm around the assumed hole size.
// Press one insert into each; the hole that holds without cracking or wobble -> measurements.json hardware.*_insert_hole.
// @variant coupon: -D dummy=0
include <../lib/params.scad>
include <../lib/common.scad>
dummy = 0;
deltas = [-0.2, 0, 0.2];
$fn = 48;
difference() {
    cube([3*14 + 4, 32, 9]);
    for (i = [0:2]) {
        translate([9 + i*14, 9, 9 - P_hardware_m4_insert_depth])
            cylinder(d=P_hardware_m4_insert_hole + deltas[i], h=20);
        translate([9 + i*14, 23, 9 - P_hardware_m5_insert_depth])
            cylinder(d=P_hardware_m5_insert_hole + deltas[i], h=20);
        translate([9 + i*14, 2.5, 8.4]) label(str(deltas[i]), 2.5, 1);
    }
}
