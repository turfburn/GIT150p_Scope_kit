// Controller case for the Guition JC4827W543 4.3" touch panel + 4x6 driver carrier + 2S battery.
// 2026-11-15 draft; 2026-11-17 rev B: retargeted to the JC4827W543 (120 x 70.2, holes 112.6 x 62.1, back-side parts from
// docs/vendor/JC4827W543/structure_2.png), GX12-4 motor socket replaces the cable notch + tie bar, hidden 7.9 x 1.76
// magnets (0.36 skin, 30 mm square) replace the 10 x 3 outside pockets, carrier clearance raised over the ESP32 module.
// include <params.scad> and <common.scad> first.
//
// Frame: x, y as seen from the BACK (the vendor back-side drawing, USB-C on the right), origin = display PCB
// centre; z = 0 at the case front face, +z toward the back cover. Looking at the screen from the front, left/right swap.
//
// 2026-11-19 rev C: battery door slides in from the right (USB-C) edge (no screws; see the rev C block).
// PRINT NOTE: the cover needs supports ONLY inside the door recess (its floor's underside); see the rev C block.
// Parts:  shell  (front bezel + walls, one piece, prints face down, no supports)
//         cover  (back panel: PCB clamp columns, carrier standoffs, battery cradle, cable tie bar, magnet pockets;
//                 prints outer face down)
//         (rev B 11-18: the glued switch plate is gone; the XA007 module screws to a boss inside the top wall)
// Fixing (rev B 11-18b, short screws): 4x M3x10 (M3x8 also holds) socket/button head. Each cover column is a tube open
//         at the back: the screw drops down it onto a COL_FLOOR floor just above the display PCB, then through the floor
//         and the PCB hole into an M3 heat-set insert in the front boss. One screw set clamps cover + display + shell.
//         Carrier and XA007: M2.5 thread-forming straight into the plastic (no inserts).

// ---------------- inputs (measurements.json "controller"; DRAFT defaults until calipered) ----------------
PW = P_controller_disp_pcb_w;  PH = P_controller_disp_pcb_h;
HPX = P_controller_disp_hole_pitch_x;  HPY = P_controller_disp_hole_pitch_y;
GW = P_controller_disp_glass_w;  GH = P_controller_disp_glass_h;
AW = P_controller_disp_active_w;  AH = P_controller_disp_active_h;
PT    = need(P_controller_disp_pcb_t, 1.6, "controller.disp_pcb_t");
STACK = need(P_controller_disp_stack, 5.5, "controller.disp_stack");
BACKP = need(P_controller_disp_back_parts, 5.0, "controller.disp_back_parts");
CT = P_controller_carrier_t;  CW = P_controller_carrier_w;  CHH = P_controller_carrier_h;
CHX = P_controller_carrier_hole_pitch_x;  CHY = P_controller_carrier_hole_pitch_y;
CPH   = need(P_controller_carrier_parts_h, 20, "controller.carrier_parts_h");
CTAIL = need(P_controller_carrier_tails, 2.5, "controller.carrier_tails");
BL = P_controller_battery_l;  BW = P_controller_battery_w;  BT = P_controller_battery_t;
// XA007 (the author 11-18, caliper); heights from the tab's top (component) face, positions from the tab hole centre
LVW = P_controller_switch_lever_w;        // lever, along the 29 mm length
LVT = P_controller_switch_lever_t;        // lever, along its travel
KT  = P_controller_switch_travel;
LVH = P_controller_switch_lever_h;        // lever above the housing
SWH = P_controller_switch_housing_h;      // housing top above the tab face
SW_H2HS = P_controller_switch_hole_housing - 2.7/2;            // hole centre to the housing's near edge (4.70)
SW_LV0 = SW_H2HS + P_controller_switch_housing_lever;          // hole centre to the lever's near face, tab-side end (7.95)
MD = need(P_controller_magnet_d, 10, "controller.magnet_d");
MT = need(P_controller_magnet_t, 3, "controller.magnet_t");
GX_D = need(P_controller_gx12_hole_d, 12.3, "controller.gx12_hole_d");   // GX12-4 panel hole (M12 thread)
flag_draft(P_controller_disp_pcb_t, 1.6, "controller.disp_pcb_t");
flag_draft(P_controller_disp_stack, 5.5, "controller.disp_stack");
flag_draft(P_controller_disp_back_parts, 5.0, "controller.disp_back_parts");
flag_draft(P_controller_carrier_parts_h, 20, "controller.carrier_parts_h");
flag_draft(P_controller_carrier_tails, 2.5, "controller.carrier_tails");
flag_draft(P_controller_magnet_d, 10, "controller.magnet_d");
flag_draft(P_controller_magnet_t, 3, "controller.magnet_t");
flag_draft(P_controller_gx12_hole_d, 12.3, "controller.gx12_hole_d");

// ---------------- layout ----------------
WALL = 2.4; LIP = 1.6; GGAP = 1.0;          // front lip; lip-to-glass gap = foam gasket space: 1.5-2 foam -> 1.0 (33-50 % squeeze, set by the bosses, not the glass)
CLR = 0.5;                                  // PCB to wall, left + top
BAND = 7.0;                                 // right + bottom: room for the P1 / P2 / P4 plugs (side entry) and the USB plug
RI = 1.5; RO = RI + WALL;            // 1.5: a sharp PCB corner still clears with the 0.5 gap
CX0 = -PW/2 - CLR; CX1 = PW/2 + BAND; CY0 = -PH/2 - BAND; CY1 = PH/2 + CLR;     // cavity
OX0 = CX0 - WALL; OX1 = CX1 + WALL; OY0 = CY0 - WALL; OY1 = CY1 + WALL;         // outline
LIP_OV = 3.0;                               // lip over the glass edge: a 3 mm band for the foam gasket
WIN_W = GW - 2*LIP_OV; WIN_H = GH - 2*LIP_OV; WIN_CH = 1.0;
Z_PCB = LIP + GGAP + STACK;                 // display PCB front face
Z_PB  = Z_PCB + PT;                         // display PCB back face
LOW_CLR = 4.3;                              // rev B: carrier overlaps the ESP32-S3 module corner (3.3 tall) + 1 gap
CSTAND = max(4, CTAIL + 1.5);
CST_D = 6.0;                                // carrier standoffs (11-18b: 4.4 -> 6.0 for M2.5). Corner holes A1/N1/A20/N20 and B1/M1/B20/M20 stay unsoldered
M25_PILOT = 2.2;                            // M2.5 thread-forming pilot in PETG (11-18b: 1.7 was an M2 pilot, too small)
Z_CI = Z_PB + LOW_CLR + CPH + CT + CSTAND;  // cover inner face = shell rim
COV_T = 3.6; Z_CO = Z_CI + COV_T;           // 3.6: room for flush magnet pockets from outside
SKIRT_T = 1.6; SKIRT_H = 3.0; SKIRT_C = 0.25;
HOLES = [for (sx=[-1,1], sy=[-1,1]) [sx*HPX/2, sy*HPY/2]];
BOSS_D = 7.0; INS_D = 3.7; INS_L = 5.8; M3_CLR = 3.4;
COL_FLOOR = 3.0;                            // screw seat above the PCB back face (inside the bare r 3.6 landing, under the 4.3+ parts)
COL_D = 11; COL_BORE = 6.2;                 // tube above the floor; clipped to the walls (-0.25) and the battery pocket. M3 head 5.5-5.7
SCREW_L = 10;
INS_Z0 = max(0.8, Z_PCB - INS_L);           // insert pocket floor (keep >= 0.8 of front face)
TIP_Z = Z_PB + COL_FLOOR - SCREW_L;
CC = [-3, 0];                               // carrier centre (long side along x, over the display's low middle zone)
CHOLES = [for (sx=[-1,1], sy=[-1,1]) CC + [sx*CHX/2, sy*CHY/2]];
BC = [45.5, 0];                             // battery centre, long side along y, harness end toward -y
CRADLE_H = 8; CRADLE_T = 1.6; CRADLE_C = 0.5; HARN_GAP = 12;
USB_Y = PH/2 - 29.9; USB_Z = Z_PB + 1.65; USB_W = 14; USB_H = 9;        // JC drawing: USB1 y 25.2..34.6 from the top edge
USB_FACE = 113.7 - PW/2;                    // receptacle mouth at the main-body edge (6.3 inside the ear tips)
GX_Y = 0; GX_NUT = 16;                      // GX12-4 motor socket, left wall (carrier J2 faces it); nut across corners
GX_Z = (Z_PB + BACKP + Z_CI - SKIRT_H)/2;   // centred between the display back parts and the cover skirt
// XA007 power switch (29 x 13 board, lever 15.2 above the board underside, Ø2.7 hole on a tab off one long edge).
// Board parallel to the top wall, parts toward the wall, lever out through a slot, 29 mm length along x, tab toward
// the front face (-z), so the boss's self-supporting teardrop points away from the switch housing. One M2.5 thread-forming screw through the tab into a boss on the wall's inner face. The boss length sets
// the housing-to-wall gap (SW_HG), so the lever stands SW_OUT proud; shim with a washer if the real module differs.
SW_L = 29; SW_W = 13; SW_PT = 1.6;            // vendor drawing; SW_PT STAND-IN (context only)
SW_BE = 2.6;                                  // STAND-IN (photo): hole centre to the board's near edge (context only)
SW_HG = 0.3;                                  // housing top to the wall's inner face
SW_BOSS = SWH + SW_HG;                        // boss: wall inner face to the tab face
SW_OUT = SWH + LVH - SW_BOSS - WALL;          // lever proud of the outer face
SW_BOSS_D = 6.0; SW_PILOT = M25_PILOT;        // M2.5 thread-forming into PETG, no insert (11-18b: 1.7 would not take M2.5)
SW_X = 0;                                     // centred: plugs + leads (~10 each end) stay clear of the battery cradle (x > 29).
                                              // Lever assumed in line with the tab hole along x (not measured).
// 11-20 (the author): SW_FLIP puts the screw boss on the BACK side of the lever (tab toward the cover) instead of the front.
// The boss can't simply swap sides (it would land in the cover skirt), so it sits as high as the skirt allows and the
// whole switch moves toward the front face: the lever slot moves ~6.9 toward the screen. OFF = lever toward the boss.
SW_FLIP = true;
SW_DIR = SW_FLIP ? -1 : 1;                     // from the tab hole toward the housing/lever, along z
SW_HZ = SW_FLIP ? Z_CI - SKIRT_H - 0.5 - SW_BOSS_D/2 - 0.5     // boss top 0.5 under the cover skirt
               : Z_PB + 2.5 + 0.6 + SW_BOSS_D/2/sin(45);      // rev B: boss tip over the 2.5-tall power-IC zone at x 0
SW_Z = SW_HZ + SW_DIR*(SW_LV0 + (KT + LVT)/2); // slot centre (middle of the lever's swept range)
SW_SLOT = [LVW + 0.8, KT + LVT + 0.8];        // x (across), z (along the travel)
SW_HSL = 2*(SW_DIR*(SW_Z - SW_HZ) - SW_H2HS);  // housing length, assumed symmetric about the travel (context only)
SW_HOUSE = SW_DIR > 0 ? [SW_HZ + SW_H2HS, SW_HZ + SW_H2HS + SW_HSL] : [SW_HZ - SW_H2HS - SW_HSL, SW_HZ - SW_H2HS];   // housing z range
OC = [(OX0 + OX1)/2, (OY0 + OY1)/2];
MAG_C = [9, -8];                            // the author's rear shell used (11, -8); 9 keeps the pockets off the battery cradle wall
MAG_SQ = 30; MAG_SKIN = 0.36; MAG_PD = 8.3;  // hidden pockets, opened from the inside, 0.36 skin on the outer face
MAGS = [for (sx=[-1,1], sy=[-1,1]) MAG_C + [sx*MAG_SQ/2, sy*MAG_SQ/2]];

// ---------------- rev C (2026-11-19, r3): edge-slide battery door ----------------
// The door slides in -x from the right (USB-C) case edge and becomes the back surface over x D_XF..OX1, y D_YN..D_YP,
// covering the pack AND the two right clamp-screw bores (take the door off to reach those screws).
//   - Recess D_T deep in the cover; its floor (D_ZB - Z_CI = 1.6 thick) carries the right clamp columns and seals
//     their bores. Full-thickness opening only over the pack pocket.
//   - Long sides: 45-deg dovetail rails (D_OV overlap) over a 0.6 vertical land; far (-x) end: the same 45-deg
//     undercut = the catch that holds that end down; +x end: a lip that drops onto the shell rim (stepped seam).
//   - Lock (r5, 11-19): copied from the stock CyberBrick remote's battery door (obj_17 on obj_19, measured from the
//     STLs; see renders/cyberbrick_door_reference_*.png). Stock: the door's two tongues ride directly on the back
//     face of the bay lip (zero design clearance); near the trailing (edge) end each tongue carries a rigid 0.5 bump
//     (1.5 flat, ~33-deg ramps) that rides the lip for the last ~6 mm and drops into a 0.5 dimple (2.0 flat, ~45-deg
//     walls) at full close; the free space behind the tongue gives the flex. Here: our dovetail flank is the tongue
//     face, the bump sits on it 6.2 from the edge as stock, the cover flank gets the dimple and an entry chamfer, and
//     a 0.5 relief in the floor under each rail edge near the edge end stands in for the stock's free space.
// PRINT: the cover still prints outer face down. SUPPORTS ONLY INSIDE THE DOOR RECESS: its floor (the recess ceiling
// as printed, 2.0 above the bed, around the pack opening and over the two right bores) is unsupported otherwise.
// Paint/enforce supports on the downward faces at print z 1.0..2.0 inside the recess footprint (x > D_XF - 2);
// flat ceiling, easy removal. Nothing else on the cover needs support. The door prints outer face down, no supports.
// All fits are STAND-IN until printed.
DOOR = true;                                 // false = rev B cover (no door)
D_X0 = BC[0] - BW/2 - CRADLE_C; D_X1 = BC[0] + BW/2 + CRADLE_C;    // pack opening = cradle pocket (30 x 53)
D_Y0 = BC[1] - BL/2 - CRADLE_C; D_Y1 = BC[1] + BL/2 + CRADLE_C;
D_C    = 0.2;                                // STAND-IN rail clearance (normal to the faces)
D_SINK = 0.2;                                // door outer face below the cover face
D_ZB = Z_CI + 1.6;                           // recess floor = door underside (floor 1.6 >= 1.4 round the bores)
D_ZT = Z_CO - D_SINK;                        // door outer face
D_OV = 1.2;                                  // 45-deg overlap (rails + far end)
D_VZ = D_ZT - D_OV;                          // bottom of the 45-deg flank; vertical land D_ZB..D_VZ below it
D_YP = HPY/2 + COL_BORE/2 + 0.05;            // +y edge (outer face) just outside the +y bore: the screw head still passes
D_YN = -36.5;                                // -y edge (plenty of room on this side)
D_XF = D_X0;                                 // far edge (outer face) = pocket edge; its undercut stays 0.87 off the magnets
D_LX = CX1 + 0.3;                            // edge lip: drops onto the shell rim from here to the case edge
D_GX = [60.5, 63, 65.5, 68];                 // glove grip grooves (x), across y +-16
D_BH = 0.5;                                  // bump height, normal to the flank (stock 0.5). Net ride interference D_BH - D_C
D_BX = OX1 - 6.2;                            // bump centre x, closed (stock: 6.2 from the trailing edge)
D_BF = 1.5; D_BA = 33;                       // bump flat length, ramp angle (stock)
D_DF = 2.0; D_DA = 45;                       // dimple flat length, wall angle (stock)
D_REL = 0.5;                                 // floor relief under each rail edge, x 60 -> edge (lets the door edge give)
echo(str("DOOR: ", OX1 - D_XF, " x ", D_YP - D_YN, " x ", D_ZT - D_ZB, " (x ", D_XF, "..", OX1, ", y ", D_YN, "..", D_YP,
         "), +y rail bottom ", D_YP + D_OV, ", groove ", D_YP + D_OV + D_C, ", wall to OY1 ", OY1 - (D_YP + D_OV + D_C),
         ", far undercut x ", D_XF - D_OV - D_C*sqrt(2), " (magnet pocket edge ", MAG_C[0] + MAG_SQ/2 + MAG_PD/2, ")",
         ", bump ", D_BH, " at x ", D_BX, " (net ride interference ", D_BH - D_C, ")"));

// ---------------- rev C2 (2026-11-19, r2): closed battery pocket + screw-on cleat / thumbscrew shoe ----------------
// Pocket (the author 11-19): the rev B cradle was an 8 mm collar with no bottom; the pack must be fully enclosed so it can't
// drop or rotate. Walls round the pack down to a SOLID floor; pack top P_TOPGAP under the door. Harness slot through
// the -y end wall (floor kept).
// PRINT: the floor is a ceiling as the cover prints (outer face down), so it is SUPPORTED: painted from the bed up
// through the pack opening (plates_ctrl.py). The author: supports are fine here.
POCKET = true;
P_FLOOR = 1.6;                               // floor thickness
P_TOPGAP = 0.5;                              // pack top to the door underside before rev C4 (16 thick pack)
// ---------------- rev C4 (2026-11-29): roomy pocket, straight harness exit ----------------
// the author 11-29: the C3 bay (end-wall stubs + side notch) made the connector path a maze, and there still wasn't enough
// slack room. The pack does NOT have to be held tightly. So: one plain pocket, as big as the neighbours allow, no stubs,
// no crush ribs, and a wide full-height exit in the -x wall at the harness (-y) end, straight toward the open space past
// the carrier's -y edge. The door and its rails are unchanged; the pack opening grows to the pocket outline (all inside
// the door's footprint, clear of the two right clamp bores, which stay sealed by the recess floor).
//   main: x D_X0 .. P_X1 (pack 29 wide in 33.5), y D_Y0 .. D_Y1 (pinned by the right clamp columns at x >= 50.8)
//   ends: x D_X0 .. P_EX1, y P_YN .. P_YP (beyond the pack ends, -x of those columns)
//   depth: P_DEEPER more than C3 (floor underside 4.4 over the display's P1 / USB plugs at z 14.1)
P_DEEPER = 4.0;
P_X1 = 64.0;                                 // +x inner (wall outer 65.6 merges with the skirt; shell wall at 67)
P_EX1 = 49.0;                                // end extensions' +x inner (clamp column tubes start at x 50.8)
P_YN = -35.0; P_YP = 32.2;                   // end extensions' inner ends (+y wall merges with the skirt; door spans y -36.5 .. 34.2)
P_EXIT = [-35.0, -24.0];                     // harness exit (y) through the -x wall, floor to the cover, open
P_PZ = D_ZB - P_TOPGAP - BT - P_DEEPER;      // pack bottom face = floor top
P_ZB = P_PZ - P_FLOOR;                       // floor underside
module pocket2d() {
    translate([D_X0, D_Y0]) square([P_X1 - D_X0, D_Y1 - D_Y0]);
    translate([D_X0, P_YN]) square([P_EX1 - D_X0, P_YP - P_YN]);
}
module battery_pocket() {
    difference() {
        translate([0, 0, P_ZB]) linear_extrude(Z_CI - P_ZB + 0.01) offset(CRADLE_T) pocket2d();
        translate([0, 0, P_PZ]) linear_extrude(Z_CI - P_PZ + 1) pocket2d();
        translate([D_X0 - CRADLE_T - 1, P_EXIT[0], P_PZ]) cube([CRADLE_T + 2, P_EXIT[1] - P_EXIT[0], Z_CI - P_PZ + 1]);   // exit
    }
}
// (1) COLUMNS (the author 11-27): they broke at the 90-deg step where the d BOSS_D foot (the screw seat) meets the d COL_D
// tube. The tube and foot stay exactly as before (same clip, same walls); only the two 90-deg corners of that step get
// a radius COL_STEP_R: the inside corner (foot side -> tube underside, a small concave fillet) and the tube underside's
// outer edge (convex round). Both clipped to the same skirt / pocket limits as the tube.
COL_STEP_R = 1.0;
module col_allowed2d() {
    difference() {
        offset(max(0.5, RI - SKIRT_C)) offset(-max(0.5, RI - SKIRT_C))
            translate([CX0 + SKIRT_C, CY0 + SKIRT_C]) square([CX1 - CX0 - 2*SKIRT_C, CY1 - CY0 - 2*SKIRT_C]);
        pocket2d();
    }
}
module col_outer2d(p) { intersection() { translate(p) circle(d=COL_D, $fn=48); col_allowed2d(); } }
module clamp_column(p) {
    z0 = Z_PB + COL_FLOOR; R = COL_STEP_R; n = 6;
    translate([0, 0, z0 + R]) linear_extrude(Z_CI - z0 - R + 0.01) col_outer2d(p);
    for (i = [0:n - 1]) let(d = (i + 0.5)*R/n, inset = R - sqrt(R*R - (R - d)*(R - d)))      // convex round, bottom edge
        translate([0, 0, z0 + i*R/n]) linear_extrude(R/n + 0.01)
            intersection() { translate(p) circle(d=COL_D - 2*inset, $fn=48); col_allowed2d(); }   // round part only; clip flats untouched
    intersection() {                                                                            // concave fillet at the foot
        translate([p[0], p[1], 0]) rotate_extrude($fn=48) difference() {
            translate([BOSS_D/2 - 0.01, z0 - R]) square([R + 0.01, R + 0.01]);
            translate([BOSS_D/2 + R, z0 - R]) circle(r=R, $fn=24);
        }
        translate([0, 0, z0 - R - 1]) linear_extrude(R + 2) col_allowed2d();
    }
}
// (2) WIRE COMBS: snap-in channels on the cover's inner face, for a few thin (<= ~1.2) wires each. Two fins W_H tall
// with W_G between them and a W_LIP catch at each tip (press the wires in past the lips). The wires run along the fins.
// Placed round the perimeter outside the carrier footprint, the switch boss and the cable boots; [x, y, run angle].
W_L = 6; W_T = 1.4; W_H = 4.0; W_G = 2.8; W_LIP = 0.75;
WCOMBS = [[-42, 27, 0], [22, 29, 0], [-42, -36, 0], [-14, -36, 0], [24, -36, 0], [-45, 2, 90], [-45, -18, 90]];
module wire_comb() {   // local: wire along x, fins at y = +-(W_G/2 .. W_G/2 + W_T), hanging from z 0 down to -W_H
    for (s = [-1, 1]) mirror([0, s < 0 ? 1 : 0, 0]) {
        translate([-W_L/2, W_G/2, -W_H]) cube([W_L, W_T, W_H + 0.01]);
        hull() {   // catch lip at the tip, 0.4 flat, tapering back into the fin over 1.2
            translate([-W_L/2, W_G/2 - W_LIP, -W_H]) cube([W_L, W_LIP + 0.01, 0.4]);
            translate([-W_L/2, W_G/2 - 0.01, -W_H]) cube([W_L, 0.02, 1.6]);
        }
    }
}
module wire_combs() { for (c = WCOMBS) translate([c[0], c[1], Z_CI]) rotate(c[2]) wire_comb(); }

// Mount (the author 11-19: magnets too weak; the r1 groove-in-the-cover looked too light). A separate CLEAT (a 60-deg
// dovetail bar, prints flat, no supports) screws to the back of the box with 4x M3x8 into M3 heat-set inserts pressed
// into the cover's outer face (pads inside give the insert its depth). It slides into a finder-style SHOE that bolts to
// the band boss (2x M4 on 24 mm, as the magnet shoe). The shoe has a closed end (stop) and an M4 THUMBSCREW through one
// wall: the tip presses the cleat's 60-deg flank, pushing it down onto the shoe floor and across into the other wall.
// The cleat is symmetric end to end, so the box goes on either way up; bolt the shoe with its closed end toward the
// mirror end of the tube so the box rests on the stop when pointing up, even with the thumbscrew loose.
// Local frame for the cleat/shoe: x = u across, y = s along the slide, z = v up from the shoe floor (= cleat wide face).
MOUNT = true;                                // false = rev B magnet pockets
CL_A = 60;                                   // flank angle from the floor
CL_H = 6.0;                                  // cleat height (wide face to the box)
CL_W2 = 30;                                  // cleat wide face (in the shoe)
CL_W1 = CL_W2 - 2*CL_H/tan(CL_A);            // cleat narrow face (on the box), 23.1
CL_X = 8;                                    // cleat centre x on the box (roughly over the centre of mass)
CL_Y0 = -37; CL_Y1 = 31;                     // cleat ends on the box (68 long)
CL_SX = [CL_X - 6, CL_X + 6]; CL_SY = [-33, 27];   // M3 screws: outside the carrier footprint (y +-20) and the pocket
CL_IND = 3.7; CL_INL = 5.8;                  // M3 heat-set insert hole (as the front bosses)
CL_PAD = 2.8;                                // pad inside the cover under each insert: 3.6 + 2.8 = 6.4 for a 5.8 insert
CL_PAD_D = 8;
SH_C = 0.3;                                  // STAND-IN flank clearance (normal-ish; applied in u)
SH_HW = 5.0;                                 // shoe wall height above its floor (cleat stands 1.0 proud: the box never touches the walls)
SH_F = 6.4;                                  // shoe floor: M4 socket head (4.0) below the floor top, 2.2 plastic under it
SH_W = 50; SH_L = 50;                        // shoe width (u), length (s; open at s 0, stop wall at s SH_L)
SH_STOP = 4;                                 // stop wall thickness
SH_BOLT = [SH_L/2 - 12, SH_L/2 + 12];        // M4 into the boss inserts (24 mm along the tube)
SH_SEAT = 2.2;
TS_D = 4.4; TS_Z = SH_HW/2;                  // thumbscrew M4 clearance, axis height above the floor
TS_S = SH_L/2;                               // thumbscrew position along s
NUT_AF = 7.0; NUT_T = 3.2;                   // M4 hex nut, dropped into a slot from the top of the +u wall
echo(str("POCKET: floor ", P_ZB, "..", P_PZ, ", pack ", P_PZ, "..", P_PZ + BT, " (door underside ", D_ZB, "), ",
         "floor to display back parts ", P_ZB - Z_PB - BACKP));
echo(str("MOUNT: cleat ", CL_W2, " / ", CL_W1, " x ", CL_H, " x ", CL_Y1 - CL_Y0, ", on the box at x ", CL_X, "; insert pads z ",
         Z_CI - CL_PAD, "..", Z_CI, " (XA007 boss top ", SW_HZ + SW_BOSS_D/2, ", housing top ", SW_HOUSE[1], ")"));

module cl_sec(c=0) {   // cleat section (u, v), grown by c in u on the flanks
    polygon([[-CL_W2/2 - c, 0], [CL_W2/2 + c, 0], [CL_W1/2 + c, CL_H], [-CL_W1/2 - c, CL_H]]);
}
module case_cleat() {  // local frame: wide face at z 0 (prints on it), box side at z CL_H; s 0 .. CL_Y1 - CL_Y0
    L = CL_Y1 - CL_Y0;
    difference() {
        intersection() {
            translate([0, L, 0]) rotate([90, 0, 0]) linear_extrude(L) cl_sec();
            translate([0, 0, -1]) linear_extrude(CL_H + 2) polygon([[-20, 2], [-CL_W2/2 + 2, 0], [CL_W2/2 - 2, 0], [20, 2],
                                                                   [20, L - 2], [CL_W2/2 - 2, L], [-CL_W2/2 + 2, L], [-20, L - 2]]);
            translate([0, L + 1, 0]) rotate([90, 0, 0]) linear_extrude(L + 2)   // 0.6 chamfer on the box-side edges
                polygon([[-30, -1], [30, -1], [30, CL_H - 0.6], [CL_W1/2 + 0.6/tan(CL_A), CL_H - 0.6], [CL_W1/2 - 0.6, CL_H + 0.01],
                         [-CL_W1/2 + 0.6, CL_H + 0.01], [-CL_W1/2 - 0.6/tan(CL_A), CL_H - 0.6], [-30, CL_H - 0.6]]);
        }
        for (x = CL_SX, y = CL_SY) translate([x - CL_X, y - CL_Y0, 0]) {
            translate([0, 0, -1]) cylinder(d=3.4, h=CL_H + 2, $fn=24);
            translate([0, 0, -1]) cylinder(d=6.2, h=1 + CL_H - 3.0, $fn=32);   // M3 head below the wide face, 3.0 under it
        }
    }
}
module case_shoe() {   // local frame: floor top at z 0, base below to -SH_F, walls up to SH_HW; channel open at s 0
    difference() {
        union() {
            hull() {   // body, 0.4 bed chamfer, 0.6 top chamfer
                translate([0, SH_L/2, -SH_F]) linear_extrude(0.01) offset(2.6) offset(-3) square([SH_W, SH_L], center=true);
                translate([0, SH_L/2, -SH_F + 0.4]) linear_extrude(SH_F + SH_HW - 1.0) offset(3) offset(-3) square([SH_W, SH_L], center=true);
                translate([0, SH_L/2, SH_HW - 0.01]) linear_extrude(0.01) offset(2.4) offset(-3) square([SH_W, SH_L], center=true);
            }
        }
        // channel: the cleat section + clearance, up through the top; mouth flare 1.5 at s 0
        difference() {
            translate([0, SH_L - SH_STOP, 0]) rotate([90, 0, 0]) linear_extrude(SH_L - SH_STOP + 1) union() {
                cl_sec(SH_C);
                translate([-CL_W1/2 - SH_C, CL_H - 0.01]) square([CL_W1 + 2*SH_C, 5]);
            }
        }
        hull() {   // mouth flare
            translate([0, -0.01, 0]) rotate([90, 0, 0]) linear_extrude(0.01) offset(delta=1.5) cl_sec(SH_C);
            translate([0, 1.5, 0]) rotate([90, 0, 0]) linear_extrude(0.01) cl_sec(SH_C);
        }
        // M4 bolts to the boss: socket heads below the floor top
        for (s = SH_BOLT) translate([0, s, 0]) {
            translate([0, 0, -SH_F - 1]) cylinder(d=4.5, h=SH_F + 2, $fn=28);
            translate([0, 0, -SH_F + SH_SEAT]) cylinder(d=8.5, h=10, $fn=40);
        }
        // thumbscrew: teardrop hole through the +u wall (tip up), nut slot from the wall top
        translate([CL_W2/2 - 3, TS_S, TS_Z]) rotate([0, 90, 0]) rotate([0, 0, 90]) linear_extrude(30) teardrop2d(TS_D);
        nut_u = CL_W2/2 + SH_C + 2.0;   // nut's inner face: 2.0 of wall between it and the channel (at the floor)
        translate([nut_u, TS_S - (NUT_AF + 0.3)/2, TS_Z - (NUT_AF/cos(30) + 0.3)/2]) cube([NUT_T + 0.3, NUT_AF + 0.3, 20]);
        // arrows on the stop wall's top: closed end -> mirror end of the tube
        for (sg = [-1, 1]) translate([sg*19, SH_L - 14, SH_HW - 0.4]) linear_extrude(1)
            polygon([[-2, -7], [2, -7], [2, 2], [4, 2], [0, 7], [-4, 2], [-2, 2]]);
    }
}
// fit coupon: 14 mm of shoe round the thumbscrew (channel open both ends, nut slot) + 20 mm of cleat
module cleat_fit_coupon() {
    translate([0, -(TS_S - 7), SH_F]) intersection() { case_shoe(); translate([-30, TS_S - 7, -SH_F - 1]) cube([60, 14, 30]); }
    translate([0, 22, 0]) intersection() { case_cleat(); translate([-30, -1, -1]) cube([60, 21, 20]); }
}

// ---------------- pod cable entry (2026-11-20) ----------------
// the author 11-20: the pod cable is hard-wired (connectors inside), so it passes through the case wall in a TPU 95A
// CLAMSHELL boot, the same section as the pod-end boot (lib/pod.scad): a U-notch in the shell's BOTTOM wall near the
// P2/P3/P5 headers it wires to; the lower half sits in the notch, the upper half on top, and the back cover holds them
// shut. Outside, a zip tie or the printed C-clip (pod_boot_clip) in the snout groove. The bore grips the cable 0.3.
// The shell is already printed (rev B): cut the notch by hand (CB_* below: 11.5 wide, U bottom 12.75 below the rim,
// centred x CB_X) or reprint the shell.
CBOOT = true;
// 11-20 (the author, photos with the scope vertical: the box hangs on the front band boss, screen out, its top wall UP toward
// the focuser, bottom wall DOWN toward the base/tripod, ends toward the guide scope and the GoTo arm): the MOTOR cable
// leaves through the TOP wall in the same edge boot (a second ctrl_case_boot), near the -x end where J2 faces; the GX12
// hole is dropped from the reprinted shell. The pod cable stays in the bottom wall ("down").
MBOOT_TOP = true;
MOTOR_GX = !MBOOT_TOP;                       // GX12 hole only on a rev B-style shell
MB_TX = -36;                                 // top-wall boot centre x: clear of the -x clamp column (flange edge 8.5 off it)
// the bottom-wall boot geometry moved to the top wall: shift in x, mirror y about the case centre (both walls 2.4)
module cb_at_top() { translate([MB_TX - CB_X, 0, 0]) translate([0, (OY0 + OY1)/2, 0]) mirror([0, 1, 0]) translate([0, -(OY0 + OY1)/2, 0]) children(); }
CB_X = 10;                                   // notch centre x (between P2 and P3; P5 at x ~39)
CB_CABLE = 5.5; CB_GRIP = 0.3;               // pod cable OD (the author 11-20); bore 0.3 under it
CB_Z = Z_CI - 7;                             // cable axis
CB_NW = CB_CABLE + 6;                        // notch width (as the pod)
CB_FL = 2.5; CB_FT = 1.6;                    // flange overhang each side, flange thickness
CB_L = 22; CB_D0 = 13; CB_D1 = 8.5;          // snout
CB_GV_T = 12; CB_GV_W = 2.8; CB_GV_D = 0.8;  // zip-tie groove (same as the pod boot, so the same C-clip fits)
function cb_d(t) = CB_D0 - (CB_D0 - CB_D1)*t/CB_L;
module cb_notch() {   // cut from the shell's bottom wall
    translate([CB_X, OY0 - 1, CB_Z]) rotate([-90, 0, 0]) cylinder(d=CB_NW, h=WALL + 2, $fn=48);
    translate([CB_X - CB_NW/2, OY0 - 1, CB_Z]) cube([CB_NW, WALL + 2, Z_CI - CB_Z + 1]);
}
module case_boot() {  // assembled frame
    y_out = OY0; y_in = CY0;
    difference() {
        union() {
            hull() {   // key in the notch, up to the rim
                translate([CB_X - CB_NW/2 + 0.15, y_out, CB_Z]) cube([CB_NW - 0.3, WALL, Z_CI - CB_Z]);
                translate([CB_X, y_out, CB_Z]) rotate([-90, 0, 0]) cylinder(d=CB_NW - 0.3, h=WALL, $fn=48);
            }
            for (y=[y_in, y_out - CB_FT]) hull() {   // flanges either side of the wall
                translate([CB_X - CB_NW/2 - CB_FL, y, CB_Z]) cube([CB_NW + 2*CB_FL, CB_FT, Z_CI - CB_Z]);
                translate([CB_X, y, CB_Z]) rotate([-90, 0, 0]) cylinder(d=CB_NW + 2*CB_FL, h=CB_FT, $fn=48);
            }
            translate([CB_X, y_out - CB_FT + 0.01, CB_Z]) rotate([90, 0, 0]) cylinder(d1=CB_D0, d2=CB_D1, h=CB_L, $fn=48);
        }
        translate([CB_X, y_in + 5, CB_Z]) rotate([90, 0, 0]) cylinder(d=CB_CABLE - CB_GRIP, h=CB_L + CB_FT + WALL + 10, $fn=40);
        translate([CB_X, y_out - CB_FT - CB_L + 0.6, CB_Z]) rotate([90, 0, 0]) cylinder(d1=CB_CABLE - CB_GRIP, d2=CB_CABLE + 2, h=0.61, $fn=40);
        translate([CB_X, y_out - CB_FT - CB_GV_T + CB_GV_W/2, CB_Z]) rotate([90, 0, 0]) difference() {   // zip-tie groove
            cylinder(d=CB_D0 + 1, h=CB_GV_W, $fn=48);
            translate([0, 0, -1]) cylinder(d=cb_d(CB_GV_T) - 2*CB_GV_D, h=CB_GV_W + 2, $fn=48);
        }
    }
}
module case_boot_half(top=true) {
    intersection() { case_boot(); translate([CB_X - 50, OY0 - 60, top ? CB_Z : CB_Z - 50]) cube([100, 100, top ? Z_CI - CB_Z : 50]); }
}
module cb_skirt_relief() {   // cover skirt cut back over the inner flange
    translate([CB_X - CB_NW/2 - CB_FL - 0.4, CY0 - 1, Z_CI - SKIRT_H - 1]) cube([CB_NW + 2*CB_FL + 0.8, SKIRT_T + SKIRT_C + 2.5, SKIRT_H + 1.01]);
}
echo(str("CBOOT: notch x ", CB_X - CB_NW/2, "..", CB_X + CB_NW/2, ", U bottom z ", CB_Z - CB_NW/2, " (", Z_CI - (CB_Z - CB_NW/2),
         " below the rim), groove dia ", cb_d(CB_GV_T) - 2*CB_GV_D));

// ---------------- motor cable boot in the existing GX12 hole + USB-C plug (2026-11-20) ----------------
// the author 11-20: the motor cable (5.5, same as the pod's) is hard-wired too, through a TPU 95A CLAMSHELL boot that fits
// the shell's existing GX12 teardrop hole (left wall), so the printed front is kept. The two halves close round the
// cable; the collar (teardrop in the wall: no spin) pushes through the hole from outside until the outer flange stops
// it; inside, a printed C-clip (PETG) snaps into the collar's groove against the wall. Zip tie or pod_boot_clip in the
// snout groove. The motor connector moves inside (to J2). Rule unchanged: never (dis)connect the motor with VM on.
MB_C = 0.1;                                  // collar clearance in the hole (radial)
MB_IN = 2.6;                                 // collar inside the wall
MB_GV0 = 0.0; MB_GV_W = 1.6; MB_GV_DIA = GX_D - 2*MB_C - 2.0;   // inner clip groove, starting at the wall's inner face
MB_FD = 18; MB_FT = 1.6;                     // outer flange
module mb_tear(d) { circle(d=d, $fn=64); rotate(90) polygon([[0, 0], [d/2*cos(45), d/2*sin(45)], [0, d/2/sin(45)], [-d/2*cos(45), d/2*sin(45)]]); }
module motor_boot() {    // assembled frame: axis along x at (GX_Y, GX_Z); outside is -x
    xo = OX0; xi = CX0;
    difference() {
        union() {
            translate([xo - 0.01, GX_Y, GX_Z]) rotate([0, 90, 0]) linear_extrude(WALL + 0.02) mb_tear(GX_D - 2*MB_C);   // in the wall
            translate([xi, GX_Y, GX_Z]) rotate([0, 90, 0]) cylinder(d=GX_D - 2*MB_C, h=MB_IN, $fn=64);                 // inside
            translate([xo - MB_FT, GX_Y, GX_Z]) rotate([0, 90, 0]) cylinder(d=MB_FD, h=MB_FT, $fn=64);                  // flange
            translate([xo - MB_FT + 0.01, GX_Y, GX_Z]) rotate([0, -90, 0]) cylinder(d1=CB_D0, d2=CB_D1, h=CB_L, $fn=48); // snout
        }
        translate([xi + MB_IN + 1, GX_Y, GX_Z]) rotate([0, -90, 0]) cylinder(d=CB_CABLE - CB_GRIP, h=MB_IN + WALL + MB_FT + CB_L + 5, $fn=40);
        translate([xo - MB_FT - CB_L + 0.6, GX_Y, GX_Z]) rotate([0, -90, 0]) cylinder(d1=CB_CABLE - CB_GRIP, d2=CB_CABLE + 2, h=0.61, $fn=40);
        translate([xo - MB_FT - CB_GV_T - CB_GV_W/2, GX_Y, GX_Z]) rotate([0, 90, 0]) difference() {   // zip-tie groove
            cylinder(d=CB_D0 + 1, h=CB_GV_W, $fn=48);
            translate([0, 0, -1]) cylinder(d=cb_d(CB_GV_T) - 2*CB_GV_D, h=CB_GV_W + 2, $fn=48);
        }
        translate([xi + MB_GV0, GX_Y, GX_Z]) rotate([0, 90, 0]) difference() {                       // inner clip groove
            cylinder(d=GX_D + 1, h=MB_GV_W, $fn=48);
            translate([0, 0, -1]) cylinder(d=MB_GV_DIA, h=MB_GV_W + 2, $fn=48);
        }
    }
}
module motor_boot_half(top=true) {
    intersection() { motor_boot(); translate([OX0 - 60, GX_Y - 50, top ? GX_Z : GX_Z - 50]) cube([100, 100, 50]); }
}
module motor_boot_clip() {   // PETG, flat: snaps into the inner groove against the wall
    ri = MB_GV_DIA/2 + 0.1; ro = ri + 2.2;
    difference() {
        cylinder(r=ro, h=MB_GV_W - 0.2, $fn=64);
        translate([0, 0, -1]) cylinder(r=ri, h=MB_GV_W + 2, $fn=64);
        translate([0, 0, -1]) linear_extrude(MB_GV_W + 2) polygon([[0, 0], [ro + 2, -(ri*0.8 + 1.8)], [ro + 2, ri*0.8 + 1.8]]);
    }
}
// USB-C plug: TPU press-in stopper for the right-wall USB opening (pull it to flash). Body 0.15 over the opening per
// side, flange outside, pull ear in the flange plane (prints flange down).
UP_I = 0.15; UP_FL = 1.5; UP_FT = 1.2;
module usb_plug() {      // assembled frame
    translate([OX1, USB_Y, USB_Z]) rotate([0, -90, 0]) {   // local z = into the wall (-x)
        linear_extrude(WALL - 0.2) rr2(0, 0, USB_H + 2*UP_I, USB_W + 2*UP_I, 2.5 + UP_I);
        translate([0, 0, WALL - 0.2]) linear_extrude(0.01) rr2(0, 0, USB_H + 2*UP_I, USB_W + 2*UP_I, 2.5 + UP_I);
        translate([0, 0, -UP_FT]) linear_extrude(UP_FT + 0.01) rr2(0, 0, USB_H + 2*UP_FL, USB_W + 2*UP_FL, 2.5 + UP_FL);
        translate([0, 0, -UP_FT]) linear_extrude(UP_FT) rr2(USB_H/2 + UP_FL + 2, 0, 5, 7, 1.5);   // pull ear, in the flange plane
    }
}
echo(str("MOTOR BOOT: collar ", GX_D - 2*MB_C, " in the ", GX_D, " hole, clip groove dia ", MB_GV_DIA, ", flange ", MB_FD,
         "; USB plug ", USB_W + 2*UP_I, " x ", USB_H + 2*UP_I));

echo(str("CASE: outline ", OX1 - OX0, " x ", OY1 - OY0, " x ", Z_CO, " deep; PCB front z ", Z_PCB, ", cover inner z ", Z_CI));
echo(str("CASE: window ", WIN_W, " x ", WIN_H, " (active ", AW, " x ", AH, ": margin ", (WIN_W - AW)/2, " / ", (WIN_H - AH)/2, ")"));
echo(str("CASE: M3x", SCREW_L, " tip z ", TIP_Z, " (insert ", INS_Z0, "..", Z_PCB, "; engagement ", Z_PCB - TIP_Z,
         ", must be > 3 and tip > ", INS_Z0, ")"));
echo(str("CASE: GX12 axis z ", GX_Z, " (nut ", GX_Z - GX_NUT/2, "..", GX_Z + GX_NUT/2, " vs back parts ", Z_PB + BACKP, " and skirt ", Z_CI - SKIRT_H, ")"));
echo(str("CASE: XA007 tab hole z ", SW_HZ, ", slot centre z ", SW_Z, ", housing z ", SW_HOUSE[0], "..", SW_HOUSE[1], ", boss ", SW_BOSS,
         " long, lever proud ", SW_OUT, ", slot ", SW_SLOT[0], " x ", SW_SLOT[1]));
if (!POCKET) echo(str("CASE: battery front z ", Z_CI - BT - CRADLE_C, " vs display back parts ", Z_PB + BACKP, " (gap ", Z_CI - BT - CRADLE_C - Z_PB - BACKP, ")"));

module rrect(x0, y0, x1, y1, r, h, z0=0) {
    translate([0, 0, z0]) linear_extrude(h) offset(r) offset(-r) translate([x0, y0]) square([x1 - x0, y1 - y0]);
}
module rr2(cx, cy, w, h, r) { translate([cx, cy]) offset(r) offset(-r) square([w, h], center=true); }

// ---------------- shell ----------------
module case_shell() {
    difference() {
        union() {
            difference() {
                rrect(OX0, OY0, OX1, OY1, RO, Z_CI);
                rrect(CX0, CY0, CX1, CY1, RI, Z_CI + 1, LIP);
            }
            difference() {   // rev B: bosses notched 0.3 clear of the glass edge (JC glass reaches the boss circles)
                for (p = HOLES) translate([p[0], p[1], LIP - 0.01]) cylinder(d=BOSS_D, h=Z_PCB - LIP + 0.01, $fn=40);
                translate([-GW/2 - 0.3, -GH/2 - 0.3, LIP - 1]) cube([GW + 0.6, GH + 0.6, Z_PCB - LIP + 1.01]);
            }
        }
        // window, 45-deg chamfer toward the front
        translate([0, 0, -0.01]) linear_extrude(LIP + 0.02) rr2(0, 0, WIN_W, WIN_H, 1.5);
        hull() {
            translate([0, 0, -0.01]) linear_extrude(0.01) rr2(0, 0, WIN_W + 2*WIN_CH, WIN_H + 2*WIN_CH, 1.5 + WIN_CH);
            translate([0, 0, WIN_CH - 0.01]) linear_extrude(0.01) rr2(0, 0, WIN_W, WIN_H, 1.5);
        }
        // front outer edge chamfer 0.8 (also beats elephant foot)
        difference() {
            translate([0, 0, -1]) rrect(OX0 - 1, OY0 - 1, OX1 + 1, OY1 + 1, RO, 1.8);
            hull() {
                rrect(OX0 + 0.8, OY0 + 0.8, OX1 - 0.8, OY1 - 0.8, RO - 0.8, 0.01);
                rrect(OX0, OY0, OX1, OY1, RO, 0.01, 0.8);
            }
        }
        // M3 heat-set pockets in the front bosses (pressed from the back before the display goes in)
        for (p = HOLES) translate([p[0], p[1], INS_Z0]) {
            cylinder(d=INS_D, h=Z_PCB - INS_Z0 + 0.01, $fn=24);
            translate([0, 0, Z_PCB - INS_Z0 - 0.8]) cylinder(d1=INS_D, d2=INS_D + 1.6, h=0.81, $fn=24);
        }
        // USB-C, right wall
        translate([CX1 - 1, USB_Y, USB_Z]) rotate([0, 90, 0]) linear_extrude(WALL + 2) rr2(0, 0, USB_H, USB_W, 2.5);
        // GX12-4 motor socket, left wall (rev B shells only; 11-20: the motor cable leaves through a top-wall TPU boot).
        // Teardrop tip toward +z (2D -x after the rotate) = up as printed face-down.
        if (MOTOR_GX) translate([OX0 - 1, GX_Y, GX_Z]) rotate([0, 90, 0]) linear_extrude(WALL + 2) {
            circle(d=GX_D, $fn=64);
            rotate(90) polygon([[0, 0], [GX_D/2*cos(45), GX_D/2*sin(45)], [0, GX_D/2/sin(45)], [-GX_D/2*cos(45), GX_D/2*sin(45)]]);
        }
        if (CBOOT) cb_notch();                       // pod cable entry (TPU boot), bottom wall
        if (MBOOT_TOP) cb_at_top() cb_notch();       // motor cable entry (same boot), top wall
        // XA007 lever slot, top wall, 0.5 chamfer outside
        translate([SW_X, CY1 - 1, SW_Z]) rotate([-90, 0, 0]) linear_extrude(WALL + 2) square(SW_SLOT, center=true);
        translate([SW_X, OY1 - 0.5, SW_Z]) rotate([-90, 0, 0])
            linear_extrude(0.51, scale=[(SW_SLOT[0] + 1)/SW_SLOT[0], (SW_SLOT[1] + 1)/SW_SLOT[1]]) square(SW_SLOT, center=true);
        // 11-20: on/off marks engraved 0.5 in the top wall: O at the boss end of the slot (off), I at the other end (on)
        for (m = [["O", SW_Z - SW_DIR*(SW_SLOT[1]/2 + 3.4)], ["I", SW_Z + SW_DIR*(SW_SLOT[1]/2 + 3.4)]])
            translate([SW_X, OY1 + 0.01, m[1]]) rotate([90, 0, 0]) linear_extrude(0.51)
                text(m[0], size=4, halign="center", valign="center", font="Liberation Sans:style=Bold");
    }
    // XA007 boss: from the wall's inner face down to the tab's top face. Prints lying sideways (shell face down), so the
    // section is a teardrop pointing toward the front face (-z): self-supporting.
    translate([SW_X, CY1 + 0.01, SW_HZ]) rotate([90, 0, 0]) difference() {
        linear_extrude(SW_BOSS + 0.01) intersection() {
            hull() {
                circle(d=SW_BOSS_D, $fn=32);
                translate([0, -SW_BOSS_D/2/sin(45)]) circle(d=0.1, $fn=4);
            }
            translate([-10, SW_FLIP ? -(SW_H2HS - 0.6) : -10]) square([20, 20]);   // flipped: tip cut 0.6 clear of the housing
        }
        translate([0, 0, -1]) linear_extrude(SW_BOSS + 2) teardrop2d(SW_PILOT);   // tip up as printed
    }
}
module teardrop2d(d) { circle(d=d, $fn=16); polygon([[0, 0], [d/2*cos(45), d/2*sin(45)], [0, d/2/sin(45)], [-d/2*cos(45), d/2*sin(45)]]); }

// ---------------- cover ----------------
module case_cover() {
    difference() {
        union() {
            rrect(OX0, OY0, OX1, OY1, RO, COV_T, Z_CI);
            // locating skirt inside the walls
            difference() {
                rrect(CX0 + SKIRT_C, CY0 + SKIRT_C, CX1 - SKIRT_C, CY1 - SKIRT_C, max(0.5, RI - SKIRT_C), SKIRT_H + 0.01, Z_CI - SKIRT_H);
                rrect(CX0 + SKIRT_C + SKIRT_T, CY0 + SKIRT_C + SKIRT_T, CX1 - SKIRT_C - SKIRT_T, CY1 - SKIRT_C - SKIRT_T, 0.5, SKIRT_H + 1, Z_CI - SKIRT_H - 0.5);
            }
            // PCB clamp columns: a d BOSS_D foot on the PCB's bare landing, then a wide tube to the cover (screw goes down it)
            for (p = HOLES) {
                translate([p[0], p[1], Z_PB]) cylinder(d=BOSS_D, h=COL_FLOOR + 0.01, $fn=40);
                difference() { clamp_column(p);   // rev C3 11-27: same tube, radiused at the foot step
                    translate([p[0], p[1], Z_PB + COL_FLOOR - 0.01]) cylinder(d=COL_BORE, h=Z_CI, $fn=40); }
            }
            wire_combs();
            // carrier standoffs
            for (p = CHOLES) translate([p[0], p[1], Z_CI - CSTAND]) cylinder(d=CST_D, h=CSTAND + 0.01, $fn=32);
            if (POCKET) battery_pocket();
            else   // rev B battery cradle (open at the harness end)
            translate([BC[0], BC[1], Z_CI - CRADLE_H]) difference() {
                linear_extrude(CRADLE_H + 0.01) offset(CRADLE_T) square([BW + 2*CRADLE_C, BL + 2*CRADLE_C], center=true);
                translate([0, 0, -1]) linear_extrude(CRADLE_H + 2) square([BW + 2*CRADLE_C, BL + 2*CRADLE_C], center=true);
                translate([-HARN_GAP/2, -BL/2 - 5, -1]) cube([HARN_GAP, 6, CRADLE_H + 2]);
            }
            if (DOOR) door_cover_add();
            if (MOUNT) for (x = CL_SX, y = CL_SY) translate([x, y, Z_CI - CL_PAD]) cylinder(d=CL_PAD_D, h=CL_PAD + 0.01, $fn=32);
        }
        // M3 clearance through the floor; head bore from the floor out through the cover (prints as a 6.2 bridge)
        for (p = HOLES) translate([p[0], p[1], 0]) {
            translate([0, 0, Z_PB - 1]) cylinder(d=M3_CLR, h=COL_FLOOR + 2, $fn=24);
            translate([0, 0, Z_PB + COL_FLOOR]) cylinder(d=COL_BORE, h=Z_CO - Z_PB - COL_FLOOR + 1, $fn=40);
        }
        // M2.5 thread-forming pilots for the carrier (2 mm into the cover plate: M2.5x8 or x10)
        for (p = CHOLES) translate([p[0], p[1], Z_CI - CSTAND - 0.01]) cylinder(d=M25_PILOT, h=CSTAND + 2, $fn=20);
        // hidden magnet pockets: open on the inner face, MAG_SKIN left on the outer (contact) face. The cover prints
        // outer face down, so the skin is the first layer + one. Drop the magnets in (same pole out on all four), glue.
        if (!MOUNT) for (p = MAGS) translate([p[0], p[1], Z_CI - 1]) cylinder(d=MAG_PD, h=COV_T - MAG_SKIN + 1, $fn=48);
        if (MOUNT) for (x = CL_SX, y = CL_SY) translate([x, y, Z_CO - CL_INL - 0.3]) {   // M3 heat-set inserts, pressed from outside
            cylinder(d=CL_IND, h=CL_INL + 1, $fn=24);
            translate([0, 0, CL_INL + 0.3 - 0.8]) cylinder(d1=CL_IND, d2=CL_IND + 1.6, h=0.81, $fn=24);
        }
        if (DOOR) door_cover_cut();
        if (CBOOT) cb_skirt_relief();
        if (MBOOT_TOP) cb_at_top() cb_skirt_relief();
    }
}

// ---------------- rev C battery door (edge slide) ----------------
module xz_extrude(y0, y1, pts) { translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) polygon(pts); }
module door_yz(c=0, up=0) {   // rail section (y-z), grown by c (normal; may be < 0), extended up by `up`; bottom stays D_ZB
    intersection() {
        offset(delta=c) polygon([[D_YN, D_ZT + up], [D_YP, D_ZT + up], [D_YP, D_ZT], [D_YP + D_OV, D_VZ], [D_YP + D_OV, D_ZB - 1],
                                 [D_YN - D_OV, D_ZB - 1], [D_YN - D_OV, D_VZ], [D_YN, D_ZT]]);
        translate([-100, D_ZB]) square([200, 20]);
    }
}
module door_xz(c=0, up=0) {   // far-end section (x-z)
    intersection() {
        offset(delta=c) polygon([[D_XF, D_ZT + up], [OX1 + 5, D_ZT + up], [OX1 + 5, D_ZB - 1], [D_XF - D_OV, D_ZB - 1], [D_XF - D_OV, D_VZ], [D_XF, D_ZT]]);
        translate([-100, D_ZB]) square([200, 20]);
    }
}
module door_body(c=0, up=0) {
    intersection() {
        translate([D_XF - 5, 0, 0]) rotate([90, 0, 90]) linear_extrude(OX1 - D_XF + 10) door_yz(c, up);
        translate([0, D_YP + 5, 0]) rotate([90, 0, 0]) linear_extrude(D_YP - D_YN + 10) door_xz(c, up);
    }
}
module yz_at(x0, len) { translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(len) children(); }
// shell over the 45-deg rail flanks only, between the door section grown by o_in and by o_out
module flank_shell2d(o_in, o_out) {
    intersection() {
        difference() { door_yz(o_out); door_yz(o_in); }
        union() {
            translate([D_YP - 0.3, D_VZ]) square([10, D_ZT - 0.3 - D_VZ]);
            translate([D_YN + 0.3 - 10, D_VZ]) square([10, D_ZT - 0.3 - D_VZ]);
        }
    }
}
// a flank feature of height h: flat length f centred on xc, ramps of angle a each side, stepped (n steps per ramp)
module flank_feature(xc, f, a, o0, h, n=4) {
    r = h/tan(a);
    yz_at(xc - f/2, f) flank_shell2d(o0, o0 + h);
    for (k = [0:n - 1]) for (sg = [-1, 1]) {
        x0 = sg > 0 ? xc + f/2 + k*r/n : xc - f/2 - (k + 1)*r/n;
        yz_at(x0, r/n + 0.01) flank_shell2d(o0, o0 + h*(1 - (k + 0.5)/n));
    }
}
module door_bumps(xc=D_BX, h=D_BH) { flank_feature(xc, D_BF, D_BA, -0.01, h + 0.01); }
module rail_dimples(xc=D_BX, h=D_BH) { flank_feature(xc, D_DF, D_DA, D_C - 0.01, h - D_C + 0.06, 3); }
// entry chamfer at the slide-in end xe: the flank opens by h at xe, tapering to nothing over 1.4 (~20 deg)
module rail_entry(xe=OX1, h=D_BH) {
    yz_at(xe, 2) flank_shell2d(D_C - 0.01, h + 0.06);
    for (k = [0:5]) yz_at(xe - (k + 1)*1.4/6, 1.4/6 + 0.01) flank_shell2d(D_C - 0.01, D_C + (h + 0.06 - D_C)*(1 - (k + 0.5)/6));
}
module door_cover_add() {
    if (!POCKET)   // rev C4: ribs dropped with the roomy pocket (the pack rides loose)
    for (y = [-14, 14], s = [-1, 1]) {   // crush ribs on the long cradle walls (STAND-IN 0.25 per side on a 29.0 pack)
        xc = s < 0 ? D_X0 - 0.8 + CRADLE_C + 0.25 : D_X1 + 0.8 - CRADLE_C - 0.25;
        xw = s < 0 ? D_X0 - 0.8 : D_X1 + 0.8;
        hull() {
            translate([xc, BC[1] + y, Z_CI - CRADLE_H]) cylinder(d=1.6, h=CRADLE_H - 1.5, $fn=16);
            translate([xw, BC[1] + y, Z_CI - CRADLE_H]) cylinder(d=1.6, h=CRADLE_H - 0.4, $fn=16);
        }
    }
}
module door_cover_cut() {
    if (POCKET) translate([0, 0, Z_CI - 1]) linear_extrude(COV_T + 2) pocket2d();      // pack opening = pocket (C4)
    else translate([D_X0, D_Y0, Z_CI - 1]) cube([D_X1 - D_X0, D_Y1 - D_Y0, COV_T + 2]);
    door_body(D_C, 2);                                                                  // recess + rails + far undercut
    rail_dimples();                                                                     // detents at full close
    rail_entry();                                                                       // bump lead-in at the case edge
    for (s = [1, -1]) {   // floor relief under each rail edge near the edge end: the door edge can give (stock: free space)
        y0 = s > 0 ? D_YP - 5 : D_YN - D_OV - D_C; y1 = s > 0 ? D_YP + D_OV + D_C : D_YN + 5;
        translate([60, y0, D_ZB - D_REL]) cube([CX1 + 0.01 - 60, y1 - y0, D_REL + 0.01]);
    }
    // edge lap: cover floor removed over the shell rim, the door's lip fills it
    translate([CX1, D_YN - D_OV - D_C, Z_CI - 0.01]) cube([OX1 - CX1 + 1, D_YP - D_YN + 2*D_OV + 2*D_C, D_ZB - Z_CI + 0.02]);
}
// the door, closed (xo = slid out toward +x)
module case_door(xo=0) {
    translate([xo, 0, 0]) difference() {
        intersection() {
            union() {
                door_body();
                door_bumps();
                translate([D_LX, D_YN - D_OV, Z_CI]) cube([OX1 + 1 - D_LX, D_YP - D_YN + 2*D_OV, D_ZB - Z_CI + 0.01]);   // edge lip
            }
            rrect(OX0, OY0, OX1, OY1, RO, 20, Z_CI - 1);                                                      // case outline
        }
        // glove grip: grooves across the edge end (push it out +x, in -x)
        for (x = D_GX) translate([x - 0.5, -16, D_ZT - 0.7]) cube([1.0, 32, 1]);
    }
}
// fit coupon: a 16 mm +y rail of the cover (entry chamfer at x = CP_L, dimple 6.2 in) and door-edge strips with bumps
// of 0.4 / 0.5 / 0.6 / 0.7 (net ride interference 0.2 .. 0.5); the strip edge is free underneath like the relieved door
CP_L = 16;
module coupon_rail() {
    difference() {
        union() {
            translate([0, D_YP - 1, D_ZB]) cube([CP_L, 5, Z_CO - D_ZB]);
            translate([0, D_YP + D_OV + D_C + 0.3, D_ZB - 1.6]) cube([CP_L, 4 - D_OV - D_C - 0.3, 1.61]);   // stiffener (rim side)
        }
        yz_at(-1, CP_L + 2) door_yz(D_C, 2);
        rail_dimples(CP_L - 6.2);
        rail_entry(CP_L);
    }
}
module coupon_strip(h) {
    difference() {
        intersection() {
            union() { yz_at(0, CP_L) door_yz(0); door_bumps(CP_L - 6.2, h); }
            translate([-1, D_YP - 8, 0]) cube([CP_L + 2, 20, 60]);
        }
        translate([CP_L/2, D_YP - 5, D_ZT - 0.4]) linear_extrude(1) text(str(round(h*10)), size=3, halign="center", valign="center");
    }
}

// ---------------- context (for checks + assembly view only) ----------------
function cv(cx0, cx1, cy0, cy1) = [cx0 - PW/2, PH/2 - cy1, cx1 - PW/2, PH/2 - cy0];   // vendor drawing (from top-left) -> frame
module zbox(r, z0, h) { translate([r[0], r[1], z0]) cube([r[2] - r[0], r[3] - r[1], h]); }
module ctx_display() {
    translate([0, 0, Z_PCB]) linear_extrude(PT) offset(2) offset(-2) square([PW, PH], center=true);   // ear corners rounded
    translate([-GW/2, -GH/2, LIP + GGAP]) cube([GW, GH, STACK]);
    difference() { ctx_display_back();   // the column landing pads (r 3.6 round the holes) are bare on the drawing
        for (p = HOLES) translate([p[0], p[1], Z_PB - 1]) cylinder(r=3.6, h=10, $fn=32); }
}
module ctx_display_back() {   // JC4827W543, mm from the drawing's top-left (back view); heights are estimates
    zbox(cv(7.2, 33.6, 13.9, 33.2), Z_PB, 3.3);                // IC1 ESP32-S3-WROOM-1
    zbox(cv(104.2, 113.7, 25.2, 34.6), Z_PB, 3.3);             // USB1 (mouth at the body edge)
    zbox(cv(108.0, 113.7, 37.0, 47.8), Z_PB, BACKP);           // P1 header (side entry, +x)
    zbox(cv(113.7, 121.0, 37.5, 47.3), Z_PB, BACKP);           // P1 plug + lead bend
    for (c = [[54.3, 65.1], [68.4, 79.3], [81.6, 92.5]]) {
        zbox(cv(c[0], c[1], 64.8, 69.7), Z_PB, BACKP);          // P2 / P3 / P4 headers (bottom edge)
        zbox(cv(c[0] + 0.5, c[1] - 0.5, 69.7, 76.5), Z_PB, BACKP);   // plugs + lead bend
    }
    zbox(cv(95.3, 102.8, 65.3, 69.7), Z_PB, BACKP);            // P5 (SH1.0, unused)
    zbox(cv(34.0, 50.0, 53.9, 72.7), Z_PB, 2.0);               // TF slot (overhangs the bottom edge ~2.5)
    zbox(cv(7.2, 10.0, 44.0, 54.8), Z_PB, 4.3);                // BOOT / RST
    zbox(cv(10.5, 24.1, 42.6, 48.7), Z_PB, 2.5);               // touch FPC connector
    zbox(cv(69.4, 95.9, 23.3, 29.6), Z_PB, 2.0);               // LCD FPC connector
    zbox(cv(34.5, 40.0, 0.0, 3.5), Z_PB, 2.0);                 // SW1 (battery button)
    for (c = [[78.8, 84.0], [100.0, 105.2]]) zbox(cv(c[0], c[1], 0.0, 4.0), Z_PB, 4.0);   // P7 speaker, P6 BAT
    zbox(cv(60, 113, 3, 62), Z_PB, 2.5);                       // power ICs, inductors, diodes
    zbox(cv(2, 118, 0.5, 69.7), Z_PB, 1.2);                    // everything else (parts stay off the ear corners)
}
module ctx_carrier() {
    zc = Z_CI - CSTAND;
    translate([CC[0] - CW/2, CC[1] - CHH/2, zc - CT]) cube([CW, CHH, CT]);
    translate([CC[0] - CW/2 + 1, CC[1] - CHH/2 + 1, zc - CT - CPH]) cube([CW - 2, CHH - 2, CPH]);
    difference() { translate([CC[0] - CW/2 + 1, CC[1] - CHH/2 + 1, zc]) cube([CW - 2, CHH - 2, CTAIL]);   // solder tails / runs
        for (p = CHOLES) translate([p[0], p[1], zc - 1]) cylinder(d=CST_D + 0.6, h=CTAIL + 2, $fn=24); }
}
module ctx_switch() {   // XA007 envelope: lever, housing, hole measured (11-18); board outline + sockets from the photo
    yt = CY1 - SW_BOSS;               // tab (component) face
    bz = SW_DIR > 0 ? SW_HZ + SW_BE : SW_HZ - SW_BE - SW_W;   // board's low-z edge
    translate([SW_X - SW_L/2, yt - SW_PT, bz]) cube([SW_L, SW_PT, SW_W]);
    translate([SW_X, yt - SW_PT, SW_HZ]) rotate([-90, 0, 0]) difference() { cylinder(d=5.4, h=SW_PT, $fn=24);
        translate([0, 0, -1]) cylinder(d=2.7, h=SW_PT + 2, $fn=16); }
    for (s = [-1, 1]) translate([SW_X + s*(SW_L/2 - 3.5) - 3.5, yt, bz + SW_W/2 - 4]) cube([7, 4.8, 8]);         // 2-pin sockets
    for (s = [-1, 1]) translate([SW_X + s*(SW_L/2 + 5) - 5, yt, bz + SW_W/2 - 4]) cube([10, 4.8, 8]);          // plugs + lead bend
    translate([SW_X - 2.75, yt, SW_HOUSE[0]]) cube([5.5, SWH, SW_HSL]);                                         // housing
    translate([SW_X - LVW/2, yt + SWH - 0.01, SW_DIR > 0 ? SW_HZ + SW_LV0 : SW_HZ - SW_LV0 - LVT]) cube([LVW, LVH + 0.01, LVT]);   // lever, tab-side end
}
module ctx_battery() { translate([BC[0] - BW/2, BC[1] - BL/2, POCKET ? P_PZ : Z_CI - BT]) cube([BW, BL, BT]); }
module ctx_usb_plug() {   // overmold 12.2 x 6.5 from just outside the receptacle, out through the wall
    translate([USB_FACE, USB_Y - 6.1, USB_Z - 3.25]) cube([30, 12.2, 6.5]);
}
module ctx_screws() {
    for (p = HOLES) translate([p[0], p[1], TIP_Z]) {
        cylinder(d=3, h=SCREW_L, $fn=16); translate([0, 0, SCREW_L]) cylinder(d=5.5, h=3, $fn=24);
    }
}
