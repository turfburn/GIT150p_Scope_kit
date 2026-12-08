// GTi AA-pocket test door (2026-12-02): fit coupon for the M18 power case.
// A plain 2.5 mm door with the stock door's bottom hinge hooks and a printable top catch. Proves the plate size,
// hinge hooks and catch before the full case (M18 shell + board) is drawn on top of the same outline.
// Frame: X across (0 = recess centre), Y up (0 = recess bottom edge), Z out of the arm (0 = door outer face, flush).
// Measurements (the author's calipers 12-02): recess 74.3 W x 74.6 H; hinge slots 8.51 wide, 9.92 in from each recess edge;
// latch well 16.03 wide, its left wall 27.93 from the recess left edge; catch (shelf underside) 7.82 above the recess
// top edge; well 11.32 deep; stock latch: U 7.62 deep, top 13.23 above the door edge; hinge tabs 8 wide x 2 thick.
// Catch: the top strip of the plate is an in-plane beam fixed at both ends (printed flat, flexes along the layers).
// The head in its middle carries a thumb pad (in the well, like the stock pad) and a ramped hook that rides over the shelf and
// drops in behind it. Press the pad DOWN to release (as the stock door's arrow). STAND-IN values marked.
// Print face down (outer face on the bed), PETG, no supports.

T = 2.5;                 // door thickness (the author)
RW = 74.3; RH = 74.6;    // recess
C = 0.3;                 // clearance per side
R_CORNER = 5.0;          // STAND-IN: corner radius (r5: 2.5 corners hit the recess corners, the author 12-05)
// hinge hooks
H_SLOT_IN = 9.92; H_SLOT_W = 8.51;
H_TRIM = 1.5;            // r5 (the author 12-05): the r4 tabs sat too wide; he cut 1.5 off each OUTER side and they fit
H_W = 7.5 - H_TRIM;      // 6.0; inner edges unchanged from r4 (x +-19.2), outer edges now +-25.2
H_T = 1.6;               // tab thickness, all behind the back face (r5: 2.0 did not quite go down the slots)
H_JOIN = 4.0;            // how far the tab runs up the back face to join the plate
H_DROP = 3.0;            // STAND-IN: how far the tab reaches below the door edge
// catch
WELL_W = 16.03; WELL_L = 27.93;            // well width, left wall from the recess left edge
// r3 (the author's print 12-04: the r2 head missed): the catch is the pair of side TABS. The slot is open at its full
// 22.58 width for the first 4 mm above the door's rim; above that the tabs narrow it to 16, with the 22.58 cavity
// continuing behind them. The head (15 wide, fits the 16) carries 22-wide wings at the stock hook depth
// (5.6-7.6 behind the face; stock U 7.62 deep, leg ~2): they enter through the open band as the door swings shut
// (back ramp pushes them down), spring up behind the tabs, and a 30-deg front ramp rests on the tabs' back corner
// with ~0.3 preload so the door is pulled in. Press the pad down ~2 mm to drop the wings and swing it out.
WIDE_W = 22.58; WING_W = 22.0; BODY_W = 15.0;
TAB_Y0 = 4.0;                              // tabs start 4 above the door rim (the author)
TAB_Z = 5.6;                               // tab back face depth (= stock hook leg front face, 7.62 - 2)
WING_Z1 = 7.6; PRELOAD = 0.3; RAMP_A = 30;
// strip fixed at BOTH ends (snap memory: one-end cantilevers fail). strain ~3*t*d/l^2 = 3*1.6*2.2/22.7^2 ~ 2.0 %
TONGUE_H = 1.6; SLOT_H = 3.4;              // r4: slot 2.6 -> 3.4 for the extra 1 mm of release travel (~3 % strain)
RAMP_UP = 1.0;                             // r4 (the author's print 12-05): not enough engagement, wings + ramps up 1 mm
SPAN = 58.4;                               // slot length, centred on the head
// r6 (the author's r5 photos 12-05): very close. The door is slightly too tall for the recess, so its top edge comes down
// TOP_TRIM (the strip and slot move down with it; the wings/ramps stay where they are, as the catch fit). The pad sat
// ~0.35 left in the notch (photo: 3.2 left gap vs 3.9 right), so the head moves right X_NUDGE.
TOP_TRIM = 0.4;                            // STAND-IN: "slightly" too tall
X_NUDGE = 0.4;

x_well = -RW/2 + WELL_L + WELL_W/2 + X_NUDGE;   // head centre (r6: -0.8)
y_top = RH - C;
tab_y = y_top + TAB_Y0 + RAMP_UP;          // where the front ramp meets the tab corner (r4: +1)
WING_B = y_top + 2.5 + RAMP_UP;                     // wing bottom: stays above the recess top edge when pressed down
WING_T = tab_y + 1.6;                      // wing top (engagement 1.6)
fz = TAB_Z + PRELOAD;                      // front ramp depth at the tab corner
echo(str("GTI_DOOR_TEST r6: plate ", RW - 2*C, " x ", RH - 2*C - TOP_TRIM, ", well centre x ", x_well, ", tabs from y ", tab_y,
         ", wings ", WING_W, " wide, y ", WING_B, "..", WING_T, ", z -", fz, "..-", WING_Z1,
         ", strip ", TONGUE_H, " fixed both ends, free half ", (SPAN - BODY_W)/2, ", release push ~", WING_T - (y_top + TAB_Y0) + 0.3, " (slot ", SLOT_H, ")"));

module rrect(w, h, r) { offset(r) offset(-r) square([w, h], center=true); }

module plate() {
    difference() {
        translate([0, (RH - TOP_TRIM)/2, -T]) linear_extrude(T) rrect(RW - 2*C, RH - 2*C - TOP_TRIM, R_CORNER);
        // travel slot under the strip (strip stays joined to the plate at both ends), rounded ends
        translate([x_well, y_top - TOP_TRIM - TONGUE_H - SLOT_H/2, -T - 1]) linear_extrude(T + 2)
            hull() for (s = [-1, 1]) translate([s*(SPAN - SLOT_H)/2, 0]) circle(d=SLOT_H, $fn=24);
    }
}

module hinge(x) {
    translate([x - H_W/2, 0, 0]) {
        // r3: the stock tabs go STRAIGHT DOWN, no lip. r4 (the author 12-05, stock door side photo): the tab is offset
        // BACK, its whole thickness behind the door's back face, joined to the back face above the edge.
        difference() {
            translate([0, -H_DROP, -T - H_T]) cube([H_W, H_DROP + C + H_JOIN, H_T]);
            // lead-in chamfer on the tip's front edge
            translate([-1, -H_DROP, -T]) rotate([45, 0, 0]) cube([H_W + 2, 1.0, 1.0], center=false);
        }
    }
}

module head() {
    y0 = y_top - TOP_TRIM - TONGUE_H;
    translate([x_well, 0, 0]) {
        // pad (front, in the 16 opening) and the block behind it down in the open band
        translate([-BODY_W/2, y0, -fz]) cube([BODY_W, 81.5 - y0, fz]);
        translate([-BODY_W/2, y0, -WING_Z1]) cube([BODY_W, WING_B + 1 - y0, WING_Z1]);
        // wings (2D x -> Y, y -> Z), extruded across WING_W: back ramp (leading face as the door closes) and a
        // 30-deg front ramp that meets the tab's back corner PRELOAD deep at tab_y
        translate([-WING_W/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(WING_W)
            polygon([[WING_B, -WING_Z1], [tab_y - 0.3, -WING_Z1], [WING_T, -WING_Z1 + 1.3],
                     [WING_T, -fz + (WING_T - tab_y)*tan(RAMP_A)], [tab_y, -fz], [WING_B, -fz]]);
    }
}

// r4b (the author 12-05): no grip ridges, so the whole front face prints flat on the bed

// DOOR_TEST_MAIN: the M18 case concept includes this file and sets it false to reuse the modules
DOOR_TEST_MAIN = true;
module hinges() for (s = [-1, 1]) hinge(s*(RW/2 - H_SLOT_IN - H_SLOT_W/2 - H_TRIM/2));
if (DOOR_TEST_MAIN) { plate(); hinges(); head(); }
