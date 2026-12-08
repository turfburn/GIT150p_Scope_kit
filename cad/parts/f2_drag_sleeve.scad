// Drag-test rig (13 G3 / 14): SLEEVE = a copy of the stator's drawtube bore (same bore, key slot, entry chamfer), raised
// on a vented skirt so the plunger (f2_drag_plunger) or the real f2_drawtube25 can be pushed through it while the sleeve
// stands on a kitchen scale. Measures O-ring drag alone, without the nut thread or the swivel. Procedure: knowledge/15.
// PETG, same profile as the stator. Print SKIRT DOWN, no supports (45-deg cone under the bore).
// BORE = printed-bore match: 38.49 is the stator bore on the scope (works, slight drag); 38.58 the looser trial.
// @variant b3849: -D BORE=38.49
// @variant b3858: -D BORE=38.58
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
BORE = 38.49;
DS_BORE_L = 30;          // long enough for ~19 mm of stroke with both rings inside (real stator bore: 23)
DS_TUBE_RO = 22;         // bore wall ~2.75 (real plug: ~2.1 to the thread root)
DS_SKIRT_RO = 31; DS_SKIRT_T = 2.6;   // 1.8 wall across the 45-deg cone
DS_SKIRT_H = 12;         // clearance under the cone for the plunger tip at full insertion
DS_FOOT_RO = 38; DS_FOOT_T = 2.5;
rb = BORE/2; ri = DS_SKIRT_RO - DS_SKIRT_T;
Z_CONE1 = DS_SKIRT_H + (ri - rb);          // inner 45-deg cone meets the bore
Z_TOP = Z_CONE1 + DS_BORE_L;
$fn = 180;
difference() {
    union() {
        rotate_extrude() polygon([
            [ri, 0], [DS_SKIRT_RO, 0], [DS_SKIRT_RO, DS_SKIRT_H],
            [DS_TUBE_RO, DS_SKIRT_H + (DS_SKIRT_RO - DS_TUBE_RO)], [DS_TUBE_RO, Z_TOP],
            [rb, Z_TOP], [rb, Z_CONE1], [ri, DS_SKIRT_H]]);
        difference() { cylinder(r=DS_FOOT_RO, h=DS_FOOT_T); translate([0, 0, -1]) cylinder(r=ri, h=DS_FOOT_T + 2); }  // foot
    }
    for (a = [0, 120, 240]) rotate(a + 30) translate([0, -8, -1]) cube([DS_SKIRT_RO + 2, 16, DS_SKIRT_H - 3 + 1]);  // air vents (O-rings seal: no trapped air)
    for (a = [0, 120, 240]) rotate(a + 90) translate([DS_FOOT_RO - 3.5, 0, -1]) cylinder(d=4.5, h=DS_FOOT_T + 2, $fn=24);  // optional screws to a board
    rotate(90) translate([0, -1.7, DS_SKIRT_H]) cube([TUBE_OD/2 + 1.4, 3.4, Z_TOP]);            // key slot, as the stator
    rotate(-90) translate([DS_FOOT_RO - 3.5, 0, DS_FOOT_T - 0.6]) linear_extrude(1)     // engraved bore size on the foot
        rotate(90) text(str(BORE), size=3.2, halign="center", valign="center");
    translate([0, 0, Z_TOP - 1.0]) cylinder(r1=TUBE_OD/2 + 0.2, r2=TUBE_OD/2 + 1.2, h=1.01);   // entry chamfer, as the stator
}
