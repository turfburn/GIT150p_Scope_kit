// TPU tab sleeve for the front light shroud (2026-11-29, r1). Replaces the Bahtinov mask's stock sleeve
// (bahtinov_flexible_part.STL) on the shroud: The author, the printed shroud with stock sleeves is a bit loose in the top
// ring, and the sleeves are a little loose on the tabs.
// Stock sleeve (measured from the STL): inner wall r 77-78.85, slot r 78.85-83.15 (0.15 clearance each side on the
// r 79-83 tab, 0.15 at the ends), outer wall 83.15-85, 10 tall, open both ends, small catch ridge.
// This one is drawn from the shroud's own tab (front_shroud.scad tab2d / catch_cut), so it follows the printed tab:
//   - same envelope: offset 2.0 round the tab = r 77..85 (outer face = the top ring's inside wall, ring ID 170 inferred)
//   - slot SLOT_C per side (STAND-IN -0.05 = a light squeeze; stock +0.15)
//   - catch ridge = the tab's V-groove filled (apex chord 82.3, 4.5 below the rim), clicks into the groove
//   - OUTSIDE ONLY: RIB_N rounded-off ribs RIB_H proud of the r 85 face, running round the arc, for grip in the ring
//   - 0.6 x 45 deg lead-in at the bottom outer edge
// Frame: tab centred on +X, z = 0 the rim plane (sleeve top against the shroud base), sleeve z -TAB_L..0.
// Print: TPU 95A, top face (z 0) down, no supports. Rib-height test set: 1 / 2 / 3 notches on the print-top face.
// @variant rib3: -D RIB_H=0.3 -D NOTCH=1
// @variant rib5: -D RIB_H=0.5 -D NOTCH=2
// @variant rib7: -D RIB_H=0.7 -D NOTCH=3
use <front_shroud.scad>

RIB_H  = 0.5;            // STAND-IN rib height proud of r 85 (the ring needs more grip; amount not measured)
NOTCH  = 0;              // test-set marker notches (0 = none)
SLOT_C = -0.05;          // STAND-IN slot clearance per side (negative = squeeze on the tab)
TAB_L  = 10;             // = front_shroud.scad TAB_L
WRAP   = 2.0;            // wall round the tab (stock: r 77 .. 85)
R_OUT  = 85.0;           // outer face radius (79 - 2 .. 83 + 2)
RIB_N  = 3; RIB_Z = [-2.0, -5.0, -8.0];
RIB_HW = RIB_H + 0.4;    // rib half-width at the base (flanks ~30-40 deg off the face)
LEAD   = 0.6;
$fn = 360;

module slot2d() { offset(delta=SLOT_C) tab2d(); }
module body2d() { offset(r=WRAP, $fn=48) tab2d(); }

module ribs() {
    for (z = RIB_Z) intersection() {
        rotate_extrude() polygon([[R_OUT - 0.3, z - RIB_HW], [R_OUT, z - RIB_HW], [R_OUT + RIB_H, z - 0.15],
                                  [R_OUT + RIB_H, z + 0.15], [R_OUT, z + RIB_HW], [R_OUT - 0.3, z + RIB_HW]]);
        translate([0, 0, -TAB_L]) linear_extrude(TAB_L)   // the arc part only (end caps start at +-7.05 deg)
            polygon([[0, 0], [100*cos(7.05), -100*sin(7.05)], [100*cos(7.05), 100*sin(7.05)]]);
    }
}

module sleeve() {
    difference() {
        union() {
            translate([0, 0, -TAB_L]) linear_extrude(TAB_L) body2d();
            ribs();
        }
        translate([0, 0, -TAB_L - 1]) linear_extrude(TAB_L + 2) slot2d();
        rotate_extrude() polygon([[R_OUT - LEAD, -TAB_L - 0.01], [R_OUT + 2, -TAB_L - 0.01], [R_OUT + 2, -TAB_L + LEAD + 2]]);
        for (k = [0:NOTCH - 1]) if (NOTCH > 0)   // test-set marker: notches in the inner wall at the bottom (print top)
            rotate((k - (NOTCH - 1)/2) * 2.5) translate([77, 0, -TAB_L]) cube([1.2, 0.8, 1.2], center=true);
    }
    intersection() {                                   // catch ridge: fills the tab's V-groove
        catch_cut();
        translate([0, 0, -TAB_L]) linear_extrude(TAB_L) offset(delta=0.01) slot2d();
    }
}

echo(str("TAB_SLEEVE: rib ", RIB_H, " (outer r ", R_OUT + RIB_H, ", ring ID 170 inferred -> ", RIB_H, " squeeze per rib), slot c ",
         SLOT_C, ", notches ", NOTCH));
mirror([0, 0, 1]) sleeve();   // top face on the bed
