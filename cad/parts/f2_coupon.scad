// Fit coupons, print first. v2.3: buttress cup thread. The cup coupon is built flipped (like the stator, lip-down) so its
// shallow loaded flank faces up and prints without supports; the nut coupons print flat like the nut. thread: 10 mm of cup thread + nut slices at 3 clearances. pocket: crown slice to test the
// M42 ring drop-in + catch screws. insert: eyepiece insert as-is (it is small) -> test bore, band, thumbscrews.
// @variant cup_thread: -D which="cup"
// @variant nut_015:    -D which="nut" -D c=0.15
// @variant nut_020:    -D which="nut" -D c=0.20
// @variant nut_025:    -D which="nut" -D c=0.25
// @variant pocket:     -D which="pocket"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
which = "cup"; c = 0.2;
if (which == "cup") difference() {
    rotate([180,0,0]) translate([0,0,-12]) union() { thread_male(CUP_PROF(0), CUP_TH_P, 10.01); translate([0,0,10]) cylinder(r=CUP_TH_MAJ/2 + 3, h=2); }
    translate([0,0,-1]) cylinder(r=CUP_TH_MAJ/2 - 3, h=20);
}
if (which == "nut") difference() {
    cylinder(d=CUP_TH_MAJ + 8, h=6, $fn=8);
    translate([0,0,-1]) thread_male(CUP_PROF(c, NUT_AX), CUP_TH_P, 8);
    translate([0,0,6-0.6]) linear_extrude(1) translate([CUP_TH_MAJ/2+1.35,0]) rotate(90) text(str(c), size=2.5, halign="center");
}
if (which == "pocket") intersection() {
    rotate([180,0,0]) translate([0,0,-CROWN_Z1]) drawtube(0);
    cylinder(r=40, h=CROWN_Z1 - POCKET_Z0 + 1.5);
}
