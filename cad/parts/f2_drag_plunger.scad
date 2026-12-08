// Drag-test rig: PLUNGER = the bottom 40 mm of f2_drawtube25's tube (OD 38, ID 32, key rib, the two 90-deg V glands
// at the same 10 mm spacing and distance from the tube end) under a flat push cap. Fit the two AS568-028 (1.78) O-rings,
// grease as on the scope, push it through f2_drag_sleeve standing on a kitchen scale. Procedure: knowledge/15.
// The cap has a Ø6 cord hole (knot inside the tube) for a pull test with a luggage scale.
// PETG like the drawtube. Print CAP DOWN, tube up (same layer direction as the drawtube printed crown-down), no supports.
// SQ = O-ring squeeze against the drawn 38.4 bore: sq10 = the scope's drawtube (OR_SQ 0.10); sq06 = lighter fallback.
// @variant sq10: -D SQ=0.10
// @variant sq06: -D SQ=0.06
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
SQ = 0.10;
DP_L = 40;                 // tube length below the cap
DP_CAP_D = 50; DP_CAP_T = 4;
TZ0 = TUBE_Z0;             // drawtube frame: tube end at TUBE_Z0, glands at TG_Z (10.5 / 20.5 from the end)
$fn = 180;
rotate([180, 0, 0]) translate([0, 0, -(TZ0 + DP_L + DP_CAP_T)]) difference() {
    union() {
        translate([0, 0, TZ0]) cylinder(d=TUBE_OD, h=DP_L + 0.01);
        translate([0, 0, TZ0 + DP_L]) cylinder(d=DP_CAP_D, h=DP_CAP_T);
        rotate(90) rotate([90, 0, 0]) linear_extrude(3, center=true)          // key rib, as drawtube25
            polygon([[TUBE_OD/2 - 0.5, TZ0 + 2], [TUBE_OD/2 + 1.1, TZ0 + 2], [TUBE_OD/2 + 1.1, TZ0 + 14 - 1.6], [TUBE_OD/2 - 0.5, TZ0 + 14]]);
    }
    translate([0, 0, TZ0 - 1]) cylinder(d=TUBE_ID, h=DP_L + 1);              // bore (closed by the cap)
    for (zc = TG_Z) let(rc = TUBE_OD/2 + 0.2 + SQ*OR_CS - OR_CS/2, ra = rc - OR_CS/2*sqrt(2), ro = TUBE_OD/2 + 3)
        rotate_extrude() polygon([[ra, zc], [ro, zc - (ro - ra)], [ro, zc + (ro - ra)]]);   // V glands, as drawtube25
    translate([0, 0, TZ0 + DP_L - 1]) cylinder(d=6, h=DP_CAP_T + 2, $fn=32);  // cord hole / vent
    translate([0, 0, TZ0 + DP_L + DP_CAP_T - 0.6]) linear_extrude(0.61)       // engraved squeeze label on the push face
        translate([0, 12]) text(str("SQ", round(SQ*100)), size=5, halign="center", valign="center");
}
