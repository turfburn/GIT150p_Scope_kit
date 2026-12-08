// Boss-thread coupons: 12 mm of plug thread (the length the factory bushing runs freely before the boss draft
// tightens) + 2 mm flange. Custom4 profile (RH, p 2, 60 deg), grown radially. Drawn major 44.8 / 45.0 / 45.2;
// prints ~0.4 small (Custom4 44.80 drawn -> 44.4 printed), so expect ~44.4 / 44.6 / 44.8 (factory: 44.83).
// Print flange down, no supports, no brim.
// @variant d448: -D g=0
// @variant d450: -D g=0.1
// @variant d452: -D g=0.2
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
g = 0;
difference() {
    union() {
        cylinder(d=56, h=2);
        translate([0,0,2]) thread_male(bt_c4(g), 2, 12);
    }
    translate([0,0,-1]) cylinder(d=35, h=20);
    translate([0,0,2-0.6]) linear_extrude(1) translate([0,-24.5]) text(str(BT_C4_MAJ + 2*g), size=3.5, halign="center", valign="center");
}
