// M18 power case, CONCEPT r6 (2026-12-06; r5/r4/r3 earlier 12-06, r2 2026-12-05): a printed BOX that clicks into the GTi's AA pocket like the stock door, holds
// the MIL18TO12 converter board, and takes the adapter's M18 terminal shell as its COVER (the author 12-05).
// Print part: m18_power_case.scad (one piece, printed door side up). The door outline, hinge tabs and catch come from the test door (gti_pocket_door_test.scad r6).
// Frame: X across (0 = recess centre), Y up (0 = recess bottom edge), Z out of the arm (0 = arm face / door outer face).
//
// Shell (the author's calipers, mapping confirmed 12-05): square end UP (pack enters there, slides DOWN), rounded end DOWN.
//   Tongue leg drops from the plate to the arm face at the square end; its 18.56 foot lies on the arm face above the
//   recess, over the catch. Body 93.90 - 18.56 = 75.34. Pack face 27.94 off the arm, plate back 23.95, terminal box back
//   12.46. Rim lip 2.06 thick, 1.45 per side (70.68 vs 67.77).
//   Rim notches (grid photos 12-05, two photos agree to ~0.5): one per side, 35.0..43.8 from the rounded tip at the
//   outer edge, the full lip depth (~1.4), 45-deg ends (flat bottom ~6). Leg ~3.0, foot ~2.4 thick (side photos).
// r2 (the author 12-05): the board's solder side faces the cap, because the board hangs off the shell's terminal screws on
//   its tabs, so shell + board go in as ONE unit. The parts poke through the plate into the pocket, so the unit cannot
//   slide 75 mm down rails: it pushes STRAIGHT IN (Z). The rail lips are gone. Each side wall has a both-ends snap
//   strip carrying (a) a fixed KEY that drops into the rim notch (locks Y: the pack's pull-off) and (b) two TEETH either
//   side of the notch that snap over the rim lip with a preloaded 30-deg ramp (pull the lip down onto the ledge).
//   The pack's push-on load lands on the bottom wall (rounded end).
//   Board: PCB just under the terminal box, parts into the pocket. The parts come right to both long edges (caps at
//   0-13 mm from the edge, the toroid overhangs the far end ~4), so there is no edge for a rail: the PCB rests on four
//   small shelves where the photos show bare board at the edge. The ports sit in CLOSED windows in the bottom wall
//   (cables out and down). Assembly (the author 12-06): BOARD FIRST, tilted, ports into the windows, far end down onto the
//   shelves; then the shell. No retention needed (the author).
//   12 V out: the VC+/VC- leads leave the component side straight into the pocket through the plate window, to the
//   mount's 9 V-style snap lead. The SV241's fused lead exits a hole in the bottom wall on the VC side.
// Removal: pull the pack, spread the two strips, lift the shell off, tilt the board out, unplug the snap, press the catch.
// r3 (the author's door-up print 12-06): the flat ledge seat, the key's outer face and the shelf at the VC pads came out
//   of the door-up print on tree supports: sagged, scarred seats held the shell's rounded end up, the teeth chipped when
//   it was pressed home, and the VC+ lead was jammed against that shelf. Now every rim face is 45 deg or steeper in
//   EITHER print direction: the ledge is a 45-deg V seat under the lip's outer corner, the key is chamfered both ways.
//   The VC-pad shelf is gone (fence kept), the fences sit 0.8 off the PCB edges (was 0.3), and the bottom wall has a
//   0.6 relief at PCB height so the PCB end has 1.1 to tilt in (was 0.5). Slice with supports on the build plate only.
// r4 (the author's fault list on the r2 print, 12-06):
//   1. rounded-end radius re-measured from the grid photos: R 25.25 (two photos agree, rms 0.1-0.2), not 12. The R12
//      corner fillers left a gap round the shell's corners. S_R = 25; the fillers are relieved round the PCB corners.
//   2. USB windows centred on the ports as printed: the USB-A is mid-mount (its top ~1.0 above the component face,
//      photo), the USB-C sits on the face. Each window = port + PORT_C per side; no blanket PORT_UP.
//   3. the shelf by the VC leads moves 5 mm toward the far end (v 36-42, u 0-2.0 to clear the cap), shelf restored.
//   4. the side walls run on past the leg, following its slant (LEG_SLANT STAND-IN), to close the side gap.
//   5. the board sits WIRE_GAP = 2 mm further from the shell's terminal box (more room for the terminal wires).
//   6. hinge tabs thinner (H_T 1.6 -> 1.2: door-up, their overhang prints on supports and the scar thickens them).
//   7. catch strip stiffer (TONGUE_H 1.6 -> 2.0, ~2x; release strain ~3.7 %, was ~3 %).
//   8. shell snap strips 36 -> 28 long, ~2.1x stiffer (r4c).
//   9. two board catches at the PCB's far end (r4d, the author: there is room beside the PCB edges).
// r5 (the author 12-06):
//   1. door catch bar 3.0 deep (was 2.0) on a 66 slot (was 58.4): ~2.1x the hold, release strain ~4.0 %.
//   2. 12 V lead exit hole 6.5 (was 5).
//   3. the shell SLIDES DOWN a channel (no more push-in snap strips / keys / teeth): V seat under the lip's corner and a
//      roof over the lip, along both sides and round the rounded end (platform inset 1.455 round the end: STAND-IN).
//      The rounded end stops on the bottom wall. The top end of each side wall is a beam whose tooth rides the platform
//      side in and snaps over the plate's square end, tight (15-deg wedge face). To remove: pull the pack, pry both beam
//      ends out ~2.3 with your fingers, slide the shell up ~75. SNIP the two print webs at the beam slots' ends first.
//      The shell's leads to the board need ~75 of slack for the slide (fold it into the pocket beside the board).
//   4. fix: the r4d far-end shelves floated in the board window; now joined to the walls.
// r6 (the author 12-06, r5 print):
//   1. hinge tabs: reinforced and set back like the stock door (photo 12-02): front face TAB_SET 0.5 (STAND-IN) behind
//      the plate's back face, 1.6 thick (was 1.2). r6b (the author): R0.5 fillet in the setback corner, 45-deg side flares on
//      the plate strip above the slot, 45-deg gusset over the board window (the slot portion stays 6 x 1.6).
//   2. the r5 top tooth didn't hold, and the author expected the leg's whole slanted face to be captured: the wall end is now a
//      block hanging off the beam with a HOOK over the leg's slanted outer face from z 3.5 up to the V seat plane (~22).
//      Only the leg (and anything on its inner side) pushes the beam out, at the very end of the slide. The top tooth is
//      gone. SNIP the web across each block's gap (just under the beam slot) after printing. LEG_SLANT is still a STAND-IN.
// r7 (the author 12-07, r6d in use): board 1.5 deeper (WIRE_GAP 3.5); no beam slot / gap / snip web (BEAM_RELIEF false);
//   USB windows through the plate strip too (the author doesn't use the USB ports).
// r8 (the author 12-08): stiffening rib on the door catch strip (in/out ~10x); 12 V lead hole moved to x 30.6 and opened into a
//   slot from the door side; the plate slivers between the board window and the catch slot removed.
// STAND-IN values marked. -D CONTEXT=true adds ghosts; -D VIEW=true stands it up for renders; -D SHOW_SHELL=false.

include <gti_pocket_door_test.scad>
DOOR_TEST_MAIN = false;
CONTEXT = false;
VIEW = false;
SHOW_SHELL = true;
FIT = 0.3;
// r4 overrides of the test-door values (the door test file itself is unchanged)
// r6 (the author 12-06 on the r5 print: "bottom tabs need reinforcement ... set back slightly more", check the stock door).
// Stock door side photo (12-02, 34 px/mm off the 2.5 plate): tab ~2 thick, its front face ~0.3-0.45 BEHIND the plate's
// back face (a step at the edge), root block ~2.2 deep. r4's 1.2 tab sat flush on the back face and its support scar
// faced forward into the slot. Now: front face TAB_SET behind the back face, tab back to 1.6 (1.8x the strength of 1.2),
// back face 2.1 behind the plate (stock ~2.3), and the root block joins 6 up the back face (was 4).
H_T = 1.6;                                   // hinge tab thickness (r4 1.2, test door 1.6)
H_JOIN = 6.0;                                // (door test module only; the case tab uses case_hinge's strip-shaped block)
TAB_SET = 0.5;                               // STAND-IN ("slightly more" than flush; stock ~0.3-0.45 from the photo)
// r5 (the author 12-06: "this bar thicker so this snap is much stronger"): 2.0 -> 3.0 deep, and the slot runs 58.4 -> 66
// long (ends 1.8 inside the side walls) so the free halves grow 21.7 -> 25.5. Stiffness/hold (3/2)^3 * (21.7/25.5)^3
// ~ 2.1x r4; release strain 3*3.0*2.9/25.5^2 ~ 4.0 % (r4 3.7 %), so the longer slot keeps the strain nearly where it was.
TONGUE_H = 3.0;
SPAN = 66;
// r8 (the author 12-08, video: with the pack on, the strip flexes IN/OUT, i.e. 90 deg to its up/down release; "at least 3-4x"
// stiffer in/out, up/down can get "considerably stiffer", it's still very easy to press). A rib on the strip's inner
// face (z > 0, inside the case), centred on the strip's height so it adds little up/down stiffness: RIB_B wide, RIB_H
// tall over the middle, RIB_HE at the ends where the board catches' end ribs stand (|x| > RIB_X, z >= 3.16), 45-deg
// between. Fixed-guided beam estimate: in/out ~9.7x, up/down ~1.7x (release strain unchanged: the rib sits on the
// strip's neutral line). Its edge toward the shell is pointed (45 deg) like the catch beams, for the door-up print.
RIB_B = 2.4; RIB_H = 5.0; RIB_HE = 2.0; RIB_X = 28.5;

// ---- pocket (the author 11-29 / 12-02) ----
POCKET_H = 70.0; POCKET_D = 34.93;           // 61 x 70 main square, 1-3/8" deep to the door face
POCKET_Y0 = (RH - POCKET_H)/2;               // STAND-IN: 70 centred in the 74.6 recess
POCKET_STEP = 35.09;                         // the side bumps start 35.09 above the recess bottom edge
POCKET_W_LO = 68.94; POCKET_W_HI = 60.98;    // width below / above the step

// ---- shell ----
S_L = 93.90; S_FOOT = 18.56;
S_BODY = S_L - S_FOOT;                       // 75.34
S_W = 67.77; S_WL = 70.68; S_PT = 3.99; S_LIP = 2.06;
Z_FRONT = 27.94; Z_PB = Z_FRONT - S_PT; Z_BOX = Z_FRONT - 15.48;
S_R = 25;                                    // r4: rounded-end corner radius, grid photos L7690_12 + L7714_00 fit 25.25
LEG_T = 3.0; FOOT_T = 2.4;                   // side photos, ~+-0.5
LEG_SLANT = 4.0;                             // STAND-IN (side photo L7690_15): the leg's outer face leans this far +Y from the plate back to the arm face
S_Y0 = RH + 0.3 + LEG_T - S_BODY;            // rounded tip (the leg lands just above the recess top edge)
s_y1 = S_Y0 + S_BODY;
SB_W = 59; SB_Y0 = S_Y0 + 10;                // terminal box (photo)
NOTCH_Y0 = S_Y0 + 35.0; NOTCH_L = 8.8; NOTCH_D = 1.4;   // rim notch, outer edge
nc = NOTCH_Y0 + NOTCH_L/2;                   // notch centre

// ---- box ----
WALL = 2.0;
w_in = S_WL/2 + FIT;                         // 35.64
w_out = w_in + WALL;
z_top = Z_FRONT - 0.13;                      // walls stop just under the pack face
y_bot = S_Y0 - FIT;                          // bottom wall inner face
y_walltop = s_y1 - LEG_T - 0.5;
// r5 channel + wall-end hooks (the author 12-06: slide down in, the wall ends hook the leg end, "tight", pry to release).
// The r2-r4 snap strips, keys and teeth are gone (m18_catch_coupon.scad was their test; it no longer applies).
S_INSET = (S_WL - S_W)/2;                    // 1.455: platform inset from the rim lip (STAND-IN round the rounded end)
ZC = 0.25;                                   // lip-to-roof clearance (z)
z_roof = Z_PB + S_LIP + ZC;                  // roof underside, 26.26
x_roof = S_W/2 + FIT;                        // roof inner face, FIT off the platform side (overlaps the lip 1.15)
// r6 (the author 12-06 on the r5 print: the top tooth didn't hold; "I was expecting this full front angle edge to be what got
// captured, but just the top bump"). The wall END is now a block hanging off the beam; its HOOK reaches in over the
// leg's slanted outer face for the leg's full height below the plate (z HK_Z0 .. ~22). The r5 top tooth is gone (it
// rode the platform's side for the whole 75 mm slide). Nothing else on the shell is out at the hook below the plate,
// so the beam only springs out when the leg itself arrives: the leg's inner face pushes the 45-deg ramp out, the leg
// passes, and the hook snaps in behind it. The hook's top is the V seat's 45-deg plane (so the lip slides past it and
// it prints door-up without support).
// r6c (the author 12-06 on the r6b print, "so close"): the blocks sat sprung out with the hook on the leg's corner. The r6
// hold face had zero clearance (0.13 interference at the leg's side), so it only dropped in if the shell sat within
// ~0.4 of nominal. Now square to the slide, HK_CLR 0.6 past the seated leg face (the shell can lift that much).
// r6d (the author 12-06: "the plane is wrong... the snap has to settle at same depth as slide rails, the angled rail is shaped
// the same... too deep and protrude"): the rim lip runs on down the leg's slant as a rail. The hook no longer reaches
// 2 mm in over the leg; its face sits at the roof's depth (x_roof, overlapping the rail 1.15 like the roof over the lip),
// so the leg rail settles in a groove. The V-seat ledge now stops at the fixed wall (in the block it sat in the rail's
// path). Beam spring-out at the click is ~1.2 instead of ~2.2.
BM_Z0 = 20; BM_SL = 1.2;                     // beam bottom z, slot height (the beam = wall top, z 20 .. z_top)
Y_GAP0 = 73.4; GAP = 0.8;                    // the fixed lower wall stops on the plate (plate top 73.9); gap to the block
y_blk = Y_GAP0 + GAP;                        // hanging block starts here (clear of the plate)
BM_L = 24;                                   // free beam length (slot from y_blk - BM_L): ~3 N pry at 2.3, strain ~0.8-1.2 %
k_sl = LEG_SLANT/Z_PB;
function y_leg(z) = s_y1 + k_sl*(Z_PB - z);  // the leg's outer face (shell at its nominal y)
HK_Z0 = 3.5;                                 // hook bottom: clears the foot (FOOT_T 2.4 +-0.5)
TH_X = x_roof;                               // r6d: hook face at the roof's depth (FIT off the leg side): it catches the leg's
                                             // RAIL (the rim lip runs on down the slanted leg, same section) in a groove, like the slide
TH_B = 0;                                    // r6c: hold face square to the slide (r6's 15-deg wedge only engaged within ~0.4 of nominal)
HK_CLR = 0.6;                                // r6c: hold face this far past the leg's outer face (shell seated at -FIT): slack
x_ct = S_W/2 - 0.5;                          // hold face meets the leg face here (in from its corner, radius STAND-IN)
HK_RAMP = 45;                                // entry ramp from the slide direction (the beam is soft, so 45 is easy)
function y_hold(x) = s_y1 - FIT + HK_CLR + (x_ct - x)*tan(TH_B);   // at z = Z_PB; sheared down the slant below
HK_D = y_hold(TH_X) + 0.8 + (w_in - TH_X)/tan(HK_RAMP) - s_y1;   // hook reach past s_y1 at the ramp end (~2.6)
y_end = y_leg(HK_Z0) + HK_D + 0.7;           // block end
BEAM_RELIEF = false;                         // r7: true = the r6 beam slot + gap + snip web
BM_TAB = 4; BM_TAB_W = 1.5;                  // finger tab on the block end's outside
x_c = S_WL/2; z_c = Z_PB + S_LIP;            // rim lip outer front corner

// ---- board (the author 12-02, grid photos 12-05) ----
// board coords: u across from the VC edge (0) to the B+ edge (59); v along from the far end (0) to the USB end (64).
// Seen from the front (solder side), the VC edge is at +X.
B_W = 59; B_H = 64; B_TOT = 18; B_PCB = 1.6; PIN_H = 3.0;
PORT_OUT = 2.5;                              // port faces past the PCB's rounded end (photo 2-3)
WIRE_GAP = 3.5;                              // r4 (the author): board 2 mm further from the terminal box, for the wires; r7 (the author 12-07): +1.5
b_zt = Z_BOX - PIN_H - 0.2 - WIRE_GAP;       // PCB solder face
b_zb = b_zt - B_PCB;                         // PCB component face
b_ztip = b_zb - (B_TOT - B_PCB);
b_y0 = y_bot + 0.5;                          // PCB rounded end; port faces land flush with the wall's outer face
function bx(u) = B_W/2 - u;
function by(v) = b_y0 + B_H - v;
// [u centre, width, height, top]: USB-A, USB-C. Centres from the grid photos; width x height = the standard receptacle
// shells (USB-A 13.1 x 5.7, USB-C 8.94 x 3.26), which match the photo widths. top = how far the port's top sits above
// the component face (toward the solder side). r4b, the author's photo of the r2 print measured edge to edge (USB-A
// 46 px/mm, USB-C 51 px/mm): the USB-A centre sat 1.03 toward the shell and 0.45 toward -X of its window centre;
// the USB-C 0.67 away from the shell and 0.25 toward -X. Windows re-centred by exactly those offsets.
PORTS = [[20.45, 13.1, 5.7, 1.35], [41.95, 8.94, 3.26, -0.35]];
PORT_C = 0.4;                                // window clearance per side
CAPS = [[7.3, 22.5], [7.3, 33.8], [53.8, 24.2], [53.8, 36.0]]; CAP_D = 10.5;
TOR = [23, 11.1]; TOR_D = 28; TOR_H = 12;    // toroid lying flat; height STAND-IN
VC_PADS = [[6, 41], [6, 46]];
// PCB shelves where the edge is bare (photos): [u0, u1, v0, v1, shelf?]. r4 (the author 12-06): the one by the VC leads
// crowded them; it moves 5 toward the far end (shelf kept), narrowed to u 2.0 so it clears the cap at u 7.3 v 33.8.
SHELVES = [[0, 5, 1, 12, 2], [0, 2.0, 36, 42, 1], [56.5, 59, 44, 52, 1], [57, 59, 0.5, 3, 2]];   // r4: VC-lead shelf 5 toward the far end
// shelf? 0 = fence only, 1 = shelf + fence, 2 = shelf only, stopped at the PCB edge (r4d: a board catch stands there)
// r4d (the author 12-06, photos: room beside the PCB edges): one board CATCH per long edge at the far end (the USB end is
// held by the port windows). Each is a beam fixed at both ends (ribs to the side wall) beside the PCB edge, with a
// ramped lip in the middle that snaps over the solder face as the far end is lowered onto the shelves.
// Strain ~12*t*d/L^2 = 12*1.0*1.2/26^2 ~ 2.1 %. Lip over the PCB: CB_ENG from the edge (check it misses solder joints).
CATCHES = [[1, 8], [-1, 8]];                 // [side (+1 = VC edge), v centre]
CB_L = 26; CB_T = 1.0; CB_GAP = 0.5; CB_ENG = 0.7; CB_LIP_L = 6; CB_RIB = 1.5;
FIT_B = 0.8;                                 // r3: fence to PCB edge, per side (was FIT 0.3; the author: more room)
END_RELIEF = 0.6;                            // r3: bottom-wall relief at PCB height, PCB end 0.5 -> 1.1 to the wall
LG = 1.2;                                    // r3: V-seat ledge reach inside the lip corner
SV_HOLE = [30.6, 6.5, 3.5];                  // 12 V lead exit: x, dia, z. r5 (the author 12-06): ~30 % bigger, 5 -> 6.5.
                                             // r8: x 27 -> 30.6, so its door-side slot clears the hinge tab's root + flare (x <= 26.72)

slot_y = y_top - TOP_TRIM - TONGUE_H - SLOT_H;
tor_top = by(TOR[1] - TOR_D/2);
echo(str("M18_CASE_CONCEPT r8: hook z ", HK_Z0, "..", Z_PB, " y ", y_hold(TH_X), "+slant, block y ", y_blk, "..", y_end, ", beam slot from ", y_blk - BM_L, ", shell y ", S_Y0, "..", s_y1, ", notch y ", NOTCH_Y0, "..", NOTCH_Y0 + NOTCH_L,
         ", PCB z ", b_zb, "..", b_zt, ", parts tips z ", b_ztip, " (", POCKET_D + b_ztip, " above pocket floor)",
         ", PCB y ", b_y0, "..", b_y0 + B_H, ", toroid top y ", tor_top, " (catch strip from ", slot_y + SLOT_H, ")",
         ", USB-A x ", bx(PORTS[0][0]), " z ", b_zb - PORTS[0][2], "..", b_zb, ", USB-C x ", bx(PORTS[1][0]),
         ", box ", 2*w_out, " wide"));

module shell_outline2d(grow=0) {
    offset(grow) hull() {
        translate([-S_WL/2 + S_R, S_Y0 + S_R]) circle(r=S_R, $fn=48);
        translate([ S_WL/2 - S_R, S_Y0 + S_R]) circle(r=S_R, $fn=48);
        translate([-S_WL/2, s_y1 - 1]) square([S_WL, 1]);
    }
}
module board2d() {   // in u,v
    square([B_W, B_H - 15]);
    hull() for (u = [15, B_W - 15]) translate([u, B_H - 15]) circle(r=15, $fn=48);
}
module at_uv(u, v) { translate([bx(u), by(v), 0]) children(); }

module door() {
    difference() {
        plate();
        translate([0, 0, -T - 1]) linear_extrude(T + 2) {
            // r8 (the author 12-08): the window runs up into the catch slot. The 0.24 plate sliver left between them (cut
            // short by the toroid window) was two stubs ending in free space
            translate([-30.6, 4]) square([61.2, slot_y + SLOT_H/2 - 4]);
            // toroid overhang: opens into the catch-strip slot; the strip's ends stay anchored
            translate([bx(TOR[0]) - TOR_D/2 - 1, 30]) square([TOR_D + 2, tor_top + 0.8 - 30]);
        }
    }
    case_hinges();
    head();
    strip_rib();
}
module strip_rib() {
    ys1 = y_top - TOP_TRIM; yc = ys1 - TONGUE_H/2;
    xa = x_well - SPAN/2 - 1; xb = x_well + SPAN/2 + 1;   // 1 onto the fixed plate past each slot end
    module sec(x, h) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(0.01)
        polygon([[yc - RIB_B/2, -0.5], [yc + RIB_B/2, -0.5], [yc + RIB_B/2, h], [yc, h + RIB_B/2], [yc - RIB_B/2, h]]);
    xs = [xa, -RIB_X, -RIB_X + (RIB_H - RIB_HE), RIB_X - (RIB_H - RIB_HE), RIB_X, xb];
    hs = [RIB_HE, RIB_HE, RIB_H, RIB_H, RIB_HE, RIB_HE];
    for (i = [0 : len(xs) - 2]) hull() { sec(xs[i], hs[i]); sec(xs[i + 1], hs[i + 1]); }
}

// r6 hinge tab: the hanging part sits TAB_SET behind the plate's back face (as the stock door), joined by a root block
// that fills from the back face to the tab's back. r6b (the author 12-06: "fillet or radius out the tabs onto their structural
// face ... without widening the portion that goes into the slot"). Under the tabs the plate is only the strip below the
// board window (y C..Y_STRIP), so the block is shaped to that strip:
//   - a concave R TAB_SET fillet in the setback step's inside corner (tab front face to the plate edge): removes the
//     notch where the tab's bending stress peaks; at the recess edge (y 0) it comes only 0.04 forward of the tab face;
//   - 45-deg side flares on the block from FL_Y0 (above the slot, in the pocket opening; POCKET_Y0 is a STAND-IN) to the
//     strip top, widening its footprint on the plate from 6 to 6 + 2*FL;
//   - above the strip (over the window) a 45-deg gusset instead of a flat-bottomed block (r6 hung 2.3 over the window).
// The part that enters the slot (y < FL_Y0) stays 6 wide x 1.6 thick: that section sets the strength, and only a
// thicker or wider slot portion would raise it further.
Y_STRIP = 4;                                 // plate strip top under the tabs (door() window starts at y 4)
FL_Y0 = 2.5;                                 // flares start here (pocket opening ~2.3, STAND-IN)
FL = Y_STRIP - FL_Y0;                        // flare per side at the strip top (1.5)
module case_hinge(x) {
    zt = -T - TAB_SET; zb = zt - H_T;        // tab front, back faces
    hw = H_W/2; dep = -T - zb;               // block depth behind the plate (2.1)
    translate([x, 0, 0]) difference() {
        union() {
            translate([-hw, -H_DROP, zb]) cube([H_W, H_DROP + C + 0.01, H_T]);              // hanging part
            translate([0, 0, zb]) linear_extrude(dep + 0.01) polygon([                    // root block + flares on the strip
                [-hw, C - 0.01], [hw, C - 0.01], [hw, FL_Y0], [hw + FL, Y_STRIP], [-hw - FL, Y_STRIP], [-hw, FL_Y0]]);
            hull() {                                                                         // 45-deg gusset over the window
                translate([-hw - FL, Y_STRIP - 0.01, zb]) cube([H_W + 2*FL, 0.01, dep + 0.01]);
                translate([-hw, Y_STRIP + dep - 0.01, zb]) cube([H_W, 0.01, 0.01]);
            }
            translate([-hw, 0, 0]) rotate([90, 0, 90]) linear_extrude(H_W) difference() {     // R TAB_SET fillet, step corner
                translate([C - TAB_SET, zt - 0.01]) square([TAB_SET + 0.01, TAB_SET + 0.01]);
                translate([C - TAB_SET, zt + TAB_SET]) circle(r=TAB_SET, $fn=32);
            }
        }
        translate([-hw - 1, -H_DROP, zt]) rotate([45, 0, 0]) cube([H_W + 2, 1.0, 1.0]);   // lead-in chamfer on the tip's front edge
    }
}
module case_hinges() for (s = [-1, 1]) case_hinge(s*(RW/2 - H_SLOT_IN - H_SLOT_W/2 - H_TRIM/2));

module side_wall(s) {   // s = +1 right, -1 left
    // r5 (the author 12-06): the shell SLIDES DOWN a channel instead of pushing in. Each wall carries the channel along the
    // straight sides (V seat under the lip's outer corner, roof over the lip hugging the platform); the bottom wall
    // carries it round the rounded end. The top end of each wall is a BEAM (cut free by a slot below it) carrying a
    // TOOTH that rides along the platform's side during the slide and snaps in over the plate's square end when the
    // shell reaches the bottom: tight, pry the two beam ends outward with your fingers to slide the shell back up.
    // r6: the wall's top end is a BLOCK (y_blk .. y_end, full height) hanging off the beam (wall top z BM_Z0 .. z_top,
    // free over BM_L); a slot under the beam and a vertical gap in front of the block cut it free of the fixed wall.
    // The block carries the HOOK over the leg's slanted face (replaces the r4 slanted wall end and the r5 top tooth).
    mirror([s < 0 ? 1 : 0, 0, 0]) {
        difference() {
            union() {
                translate([w_in, FIT, 0]) cube([WALL, y_end - FIT, z_top]);
                // r3 V-seat ledge: a 45-deg face through the lip's outer bottom corner (x_c, Z_PB). Both faces 45 deg,
                // so it prints clean door-up. r5: runs the full length, the lip's corner slides along it.
                // r6d: stops at the fixed wall's end; in the block it would sit in the leg rail's path
                translate([0, Y_GAP0, 0]) rotate([90, 0, 0]) linear_extrude(Y_GAP0 - S_Y0 - S_R)
                    polygon([[w_in + 0.01, Z_PB + (w_in - x_c)], [x_c - LG, Z_PB - LG],
                             [w_in + 0.01, Z_PB - LG - (w_in - x_c + LG)]]);
                // r5 roof over the lip, its inner face FIT off the platform; top on the bed when printed door-up
                translate([x_roof, S_Y0 + S_R - 0.01, z_roof]) cube([w_in - x_roof + 0.01, y_end - S_Y0 - S_R, z_top - z_roof]);
                // r6 hook over the leg's slanted outer face, HK_Z0 up to the V seat's 45-deg plane
                intersection() {
                    multmatrix([[1, 0, 0, 0], [0, 1, -k_sl, k_sl*Z_PB], [0, 0, 1, 0], [0, 0, 0, 1]])
                        translate([0, 0, HK_Z0]) linear_extrude(Z_PB - HK_Z0) polygon([
                            [TH_X, y_hold(TH_X)], [w_in + 0.01, y_hold(w_in)], [w_in + 0.01, s_y1 + HK_D],
                            [TH_X, y_hold(TH_X) + 0.8]]);
                    translate([0, y_end + 1, 0]) rotate([90, 0, 0]) linear_extrude(y_end - y_blk + 2)
                        polygon([[TH_X - 1, HK_Z0 - 1], [w_in + 1, HK_Z0 - 1], [w_in + 1, Z_PB + (w_in + 1 - x_c)],
                                 [TH_X - 1, Z_PB + (TH_X - 1 - x_c)]]);
                }
                translate([w_out - 0.01, y_end - BM_TAB, 6]) cube([BM_TAB_W, BM_TAB, z_top - 6]);   // finger tab
            }
            // r7 (the author 12-07): no beam slot / gap any more: the assembly flexes enough, and the solid wall holds better
            if (BEAM_RELIEF) {
                translate([w_in - 1, y_blk - BM_L, BM_Z0 - BM_SL]) cube([WALL + 2, BM_L + 0.01, BM_SL]);
                translate([w_in - 1, Y_GAP0, 0]) cube([WALL + 2, GAP, BM_Z0 - 0.01]);
            }
            for (i = [0:5]) translate([w_in - 1, 12 + i*9, 1.5]) cube([WALL + 2, 5, 3.5]);   // vents
        }
        // SNIP AFTER PRINTING: a 0.8 web across the gap, just under the slot, ties the fixed wall's end to the block so
        // door-up the slot's far face bridges between two anchors (an open end drew tree supports INTO the slot in r5,
        // which would glue the beam to the wall). Cut it with a flush cutter to free the beam.
        if (BEAM_RELIEF) translate([w_in, Y_GAP0 - 0.01, BM_Z0 - BM_SL - 0.8]) cube([WALL, GAP + 0.02, 0.8]);
    }
}

module shelves() {
    for (sh = SHELVES) {
        xa = bx(sh[1]); xb = bx(sh[0]); s = xa + xb > 0 ? 1 : -1;
        xi = s > 0 ? xa : xb;                   // inner edge of the shelf (under the board)
        x_edge = s*(B_W/2 + FIT_B);
        y0 = by(sh[3]); y1 = by(sh[2]);
        // shelf: from the board's bare edge strip out to the wall, bed to the PCB face
        if (sh[4] == 1) translate([min(xi, s*w_in), y0, -T]) cube([abs(s*w_in - xi) + 0.01, y1 - y0, b_zb + T]);
        // r5: the r4d shelf-only blocks stopped at the PCB edge and floated in the board window (not joined to anything);
        // they now run out to the wall like the others, under the catch beam (beam bottom 0.6 above the shelf, free to flex)
        if (sh[4] == 2) translate([min(xi, s*w_in), y0, -T]) cube([abs(s*w_in - xi) + 0.01, y1 - y0, b_zb + T]);
        // fence outside the PCB edge (locates X)
        if (sh[4] < 2) translate([min(x_edge, s*w_in), y0, -T]) cube([abs(s*w_in - x_edge) + 0.01, y1 - y0, b_zt + 0.8 + T]);
    }
}

module board_catch(s, vc) {
    xi = B_W/2 + CB_GAP; xt = B_W/2 - CB_ENG;     // beam inner face, lip tip
    zl = b_zt + 0.15;                             // lip's retaining face, just over the solder face
    z0 = b_zb + 0.6; z1 = zl + 0.4 + (xi - xt) + 0.1;
    y0 = by(vc + CB_L/2); y1 = by(vc - CB_L/2);
    mirror([s < 0 ? 1 : 0, 0, 0]) {
        // beam, with a 45-deg pointed edge on the shell side: door-up that edge faces down, and a flat one drew supports
        translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0)
            polygon([[xi, z0], [xi + CB_T, z0], [xi + CB_T, z1], [xi + CB_T/2, z1 + CB_T/2], [xi, z1]]);
        // ribs to the side wall, top face 45 deg (prints door-up without support)
        for (y = [y0 - CB_RIB, y1]) translate([0, y + CB_RIB, 0]) rotate([90, 0, 0]) linear_extrude(CB_RIB)
            polygon([[xi, z0], [w_in + 0.01, z0], [w_in + 0.01, z1 + (w_in - xi)], [xi, z1]]);
        // lip: flat underside over the PCB edge, 45-deg ramp on top that the PCB edge pushes the beam out on
        translate([0, (y0 + y1)/2 + CB_LIP_L/2, 0]) rotate([90, 0, 0]) linear_extrude(CB_LIP_L)
            polygon([[xi + 0.01, zl], [xt, zl], [xt, zl + 0.4], [xi + 0.01, zl + 0.4 + (xi - xt)]]);
    }
}

module bottom_wall() {
    difference() {
        union() {
            // full height (to z_top, like the side walls): it sits on the bed when the case prints door-side up.
            // The shell's plate above the rim lip is inset 1.45 a side, so the rim outline + FIT clears it.
            translate([-w_out, FIT, 0]) cube([2*w_out, y_bot - FIT, z_top]);
            linear_extrude(z_top) difference() {     // corner fillers follow the rounded end
                translate([-w_in, FIT]) square([2*w_in, S_R + S_Y0 - FIT]);
                shell_outline2d(FIT);
            }
            // r5: the channel roof round the rounded end (over the lip, FIT off the platform's radius)
            translate([0, 0, z_roof]) linear_extrude(z_top - z_roof) difference() {
                translate([-w_in, FIT]) square([2*w_in, S_R + S_Y0 - FIT]);
                shell_outline2d(FIT - S_INSET);
            }
        }
        // closed port windows (the author 12-06: the board just sits on the shelves, no slide-down slots). The board goes
        // in FIRST on its own: port end down and tilted, ports into the windows, then the far end lowered onto the
        // shelves; then the shell goes on. Plugs go in from outside.
        port_windows();
        // r3: relief at PCB height so the PCB end's solder-side corner clears the wall while the board tilts in
        translate([-20, y_bot - END_RELIEF, b_zb]) cube([40, END_RELIEF + 0.01, b_zt - b_zb + 1.0]);   // PCB end's flat part (r15 corners)
        // r4: the R25 fillers reach in over the PCB's R15 corners: relieve them round the PCB (FIT_B) at PCB height,
        // with room above and below for the tilt-in
        translate([0, 0, b_zb - 1.0]) linear_extrude(B_PCB + 2.0) offset(FIT_B)
            translate([B_W/2, b_y0 + B_H]) mirror([1, 0]) mirror([0, 1]) board2d();
        translate([SV_HOLE[0], -1, SV_HOLE[2]]) rotate([-90, 0, 0]) cylinder(d=SV_HOLE[1], h=S_R + 3, $fn=24);
    }
}

module port_windows() for (p = PORTS) translate([bx(p[0]) - p[1]/2 - PORT_C, -1, b_zb + p[3] - p[2] - PORT_C])
    cube([p[1] + 2*PORT_C, max(y_bot, Y_STRIP) + 2, p[2] + 2*PORT_C]);   // r7: also through the plate strip (USB-A now dips 0.2 below the arm face)
// r8 (the author 12-08: a connector on the 12 V lead, "come in from the other face"): the lead hole is a slot open to the
// DOOR side, through the door plate, from the case's bottom edge to past the R25 corner filler, so the lead goes in from
// behind with the case off the mount. The round top of the hole holds the lead.
sv_y1 = S_Y0 + S_R - sqrt(pow(S_R + FIT, 2) - pow(SV_HOLE[0] + SV_HOLE[1]/2 - (S_WL/2 - S_R), 2)) + 0.5;
module sv_slot() translate([SV_HOLE[0] - SV_HOLE[1]/2, -1, -T - 1]) cube([SV_HOLE[1], sv_y1 + 1, SV_HOLE[2] + T + 1]);
module case_body() {
    difference() { union() { door(); side_wall(1); side_wall(-1); bottom_wall(); } port_windows(); sv_slot(); }
    shelves();
    for (c = CATCHES) board_catch(c[0], c[1]);
}

// ---- ghosts ----
module ghost_shell() {
    color([0.85, 0.15, 0.1, 0.45]) {
        translate([0, 0, Z_PB]) difference() {
            linear_extrude(S_LIP) shell_outline2d();
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0]) translate([0, 0, -1]) linear_extrude(S_LIP + 2)
                polygon([[S_W/2, NOTCH_Y0 + NOTCH_D], [S_WL/2 + 1, NOTCH_Y0 - 1], [S_WL/2 + 1, NOTCH_Y0 + NOTCH_L + 1],
                         [S_W/2, NOTCH_Y0 + NOTCH_L - NOTCH_D]]);
        }
        translate([0, 0, Z_PB]) linear_extrude(S_PT) shell_outline2d(-S_INSET);   // r5: platform inset all round (STAND-IN at the rounded end)
        translate([-SB_W/2, SB_Y0, Z_BOX]) cube([SB_W, s_y1 - LEG_T - SB_Y0, Z_PB - Z_BOX]);
        // r6: leg with its slanted outer face (LEG_SLANT STAND-IN); r6d: the rim lip (rail) runs down the leg, so the
        // leg is S_WL wide (conservative: full leg thickness; the real rail may be only part of it)
        translate([-S_WL/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(S_WL)
            polygon([[s_y1 - LEG_T, 0], [y_leg(0), 0], [s_y1, Z_PB + 0.01], [s_y1 - LEG_T, Z_PB + 0.01]]);
        translate([-S_W/2, s_y1 - LEG_T, 0]) cube([S_W, S_FOOT, FOOT_T]);
        translate([-25, S_Y0 + 6, Z_FRONT]) cube([50, S_BODY - 10, 8]);
    }
}
module ghost_board() {
    color([0.1, 0.5, 0.2, 0.9]) translate([B_W/2, b_y0 + B_H, b_zb]) mirror([1, 0, 0]) mirror([0, 1, 0])
        linear_extrude(B_PCB) board2d();
    color([0.75, 0.75, 0.2]) for (c = CAPS) at_uv(c[0], c[1]) translate([0, 0, b_ztip]) cylinder(d=CAP_D, h=b_zb - b_ztip, $fn=24);
    color([0.8, 0.45, 0.15]) at_uv(TOR[0], TOR[1]) translate([0, 0, b_zb - TOR_H])
        difference() { cylinder(d=TOR_D, h=TOR_H, $fn=36); translate([0, 0, -1]) cylinder(d=9, h=TOR_H + 2, $fn=24); }
    color([0.8, 0.8, 0.85]) for (p = PORTS) translate([bx(p[0]) - p[1]/2, b_y0 - PORT_OUT, b_zb + p[3] - p[2]]) cube([p[1], 14, p[2]]);
    color([0.9, 0.1, 0.1]) for (w = VC_PADS) at_uv(w[0], w[1]) translate([0, 0, b_zb - 22]) cylinder(d=2.6, h=22, $fn=12);
}
module ghost_pocket() {
    color([0.3, 0.3, 0.3, 0.15]) difference() {
        translate([-POCKET_W_LO/2 - 2, POCKET_Y0 - 2, -POCKET_D - 2]) cube([POCKET_W_LO + 4, POCKET_H + 4, POCKET_D - T + 2]);
        translate([-POCKET_W_LO/2, POCKET_Y0, -POCKET_D]) cube([POCKET_W_LO, POCKET_STEP - POCKET_Y0, POCKET_D]);
        translate([-POCKET_W_HI/2, POCKET_STEP - 0.01, -POCKET_D]) cube([POCKET_W_HI, POCKET_Y0 + POCKET_H - POCKET_STEP, POCKET_D]);
    }
    color([0.2, 0.2, 0.2, 0.25]) translate([0, 0, -0.6]) linear_extrude(0.5) difference() {
        translate([-60, -40]) square([120, 160]);
        translate([-RW/2, 0]) square([RW, RH]);
    }
}

module all() {
    color([0.25, 0.4, 0.65]) case_body();
    if (CONTEXT) { if (SHOW_SHELL) ghost_shell(); ghost_board(); ghost_pocket(); }
}
CONCEPT_MAIN = true;   // section scripts include this file and set it false
if (CONCEPT_MAIN) { if (VIEW) rotate([90, 0, 0]) all(); else all(); }
