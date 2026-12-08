// Button pod: wired handset with 7 Kailh Box keys + EC11 knob (brief: knowledge/16_button_pod.md; wiring:
// docs/design/button_pod.md). 2026-11-19 FIRST LAYOUT, for the author to modify. include <params.scad> and <common.scad> first.
//
// Form: a hand-controller paddle (SynScan-handset style), held in one hand, cable out of the bottom end.
//   Knob at the top end, N/S/W/E cross in the middle, OUT/IN pair (OUT on top, as the screen pad) bottom left,
//   STOP bottom right, apart from both groups.
// Frame: looking down on the keys. x right, y toward the knob end, z up; z = 0 = back face (on the bed).
//
// Parts:  tub        body: walls + floor, open on top. Prints back face down, no supports.
//         reflector  white 0.8 sheet, drops onto the floor between the bosses (or use white card instead).
//         deck       top plate: switch cutouts with 1.5 ledges, encoder panel, shroud rings, glow windows through.
//                    Prints underside down (shrouds up), no supports.
//         pipes      translucent light pipes, one per key + one for the knob: a 0.8 flange under the deck with 4 arc
//                    plugs that push up through the windows to 0.2 below the deck top. Separate prints (no
//                    multi-material): clear PETG, flange down. Press in; a dot of CA on the flange if loose.
//         boot       cable bend relief: drops into a U-notch in the bottom end wall, held down by the deck.
//         clamp      bar that squeezes the cable onto a saddle on the floor (2x M2.5 x 6-10 socket-head cap screws, heads sunk in the bar; 11-22).
//         knob       Ø32 fluted knob, press-fit on the EC11's knurled Ø6 shaft. Prints top face down.
//         leg clamp  two halves round a tripod leg (4x M3 x 10), half A carries a TAPERED dovetail rail. The pod's back
//                    has the matching channel, open at the cable end: hang the pod on the rail and it drops until the
//                    flanks meet. The rail's taper is a little steeper than the channel's (non-mating), so they touch
//                    only in a short band at the rail's lower end, not along the whole length: it seats without
//                    locking. Lift straight up. Both halves print standing on the open (lower) end.
// Material: PETG-GF throughout (grip texture). Thread-forming pilots: M2.5 2.2, M3 2.8.
// Fixing: deck -> tub with 8x M2.5 x 8 thread-forming from the top into Ø2.2 pilots (no inserts, as case rev B).
//         Tongue on the tub rim + groove under the deck: locates the deck and stops light leaking at the seam.
// Variant: SOCKET_D > 0 replaces boot + clamp with a round panel-socket hole in the end wall (detachable cable).

// ---------------- inputs (measurements.json "pod") ----------------
SW_CUT  = P_pod_sw_cutout;              // 14.0 typical: test-print first
SW_PT   = P_pod_sw_plate_t;             // 1.5
SW_BELOW = P_pod_sw_below;              // 8.3 below the plate top
ENC_BUSH = P_pod_enc_bushing_d;         // M7
ENC_BODY = P_pod_enc_body;              // 12 square
ENC_TAB_R = P_pod_enc_tab_r;            // undef -> no tab hole
CABLE_OD = need(P_pod_cable_od, 6.0, "pod.cable_od");
ENC_SHAFT_ABOVE = P_pod_enc_shaft_above;  // 20: shaft top above the body's mounting face
ENC_KNURL = P_pod_enc_knurl_l;            // 12: knurled length above the bushing
ENC_SHAFT_D = P_pod_enc_shaft_d;          // 6
LEG_D = need(P_pod_leg_d, 30, "pod.leg_d");
flag_draft(P_pod_leg_d, 30, "pod.leg_d");
MOD_W = need(P_pod_module_w, 25, "pod.module_w");
MOD_L = need(P_pod_module_l, 38, "pod.module_l");
MOD_HX = need(P_pod_module_hole_x, 20, "pod.module_hole_x");
MOD_HE = need(P_pod_module_hole_y, 2.4, "pod.module_hole_y");   // 11-20: hole centre in from the far (non-connector) end
MOD_CH = P_pod_module_comp_h;           // 9.4: tallest part (pin headers) above the board, component side
MOD_CONN_H = P_pod_module_conn_h;       // 5.4: PH2.0 connector above the board
MOD_SOLDER_H = P_pod_module_solder_h;   // 2.0: underside (solder side) protrusions
flag_draft(P_pod_cable_od, 6.0, "pod.cable_od");
flag_draft(P_pod_module_w, 25, "pod.module_w");
flag_draft(P_pod_module_l, 38, "pod.module_l");
flag_draft(P_pod_module_hole_x, 20, "pod.module_hole_x");
flag_draft(P_pod_module_hole_y, 2.4, "pod.module_hole_y");
if (is_undef(ENC_TAB_R)) echo("DRAFT: pod.enc_tab_r unknown, no anti-rotation tab hole (nut + lock washer only)");

SOCKET_D = 0;                           // 0 = hard-wired cable (boot + clamp); e.g. 12.3 for a GX12 panel socket

// ---------------- outline: hull of three circle pairs (convex) ----------------
C_TOP = [12, 66];  R_TOP = 14;          // knob end: 52 wide
C_MID = [30, 0];   R_MID = 12;          // cross: 84 wide (the widest point, where the hand cups it)
C_BOT = [26, -90]; R_BOT = 12;          // grip / cable end: 76 wide, flat end at y = -102
Y_TOP = C_TOP[1] + R_TOP;  Y_BOT = C_BOT[1] - R_BOT;
module outline(off=0) {
    offset(r=off) hull() for (c=[C_TOP, C_MID, C_BOT], s=[-1,1])
        translate([s*c[0], c[1]]) circle(r = c==C_TOP ? R_TOP : c==C_MID ? R_MID : R_BOT, $fn=96);
}

// ---------------- heights ----------------
FLOOR = 2.4; WALL = 2.4;
// 11-22 (the author): the printed tub was too shallow. The module with Dupont connectors on its headers and the wires out
// the top stands ~25 above the board underside; the switch wires + solder hang ~9 below the deck top. Was 17.0.
// Board underside = floor top + MOD_STAND (0.8 reflector + 2.0 solder side + 0.4, see "module"), so:
MOD_WIRED_H = P_pod_module_wired_h;     // 25 measured
SW_WIRE = P_pod_sw_wire_below;          // 9 measured, from the deck top
CAV_CLR = 1.8;                          // wire tops -> deck underside (pipe flanges hang 0.8 below it)
CAV_H = max(17.0, (0.8 + P_pod_module_solder_h + 0.4) + MOD_WIRED_H + CAV_CLR);   // 30.0
DECK_T = 3.0;
Z_W  = FLOOR + CAV_H;                   // tub rim = deck underside
Z_DT = Z_W + DECK_T;                    // deck top = switch plate top
RB = 6.0;                               // back edge round (hand)
RB_TEAR = true;                         // 11-22 (the author): the full quarter round was too flat at the bed to print. Below
                                        // its 45 deg point it becomes a 45 deg chamfer (teardrop): no supports
RT = 1.5;                               // deck top edge round
TONG_W = 1.0; TONG_H = 1.2; TONG_C = 0.25;   // rim tongue / deck groove (light seal + location)
REFL_T = 0.8;                           // white reflector sheet on the floor
REFL_C = 0.3;                            // its clearance round the bosses / standoffs / strips

// ---------------- controls ----------------
// [name, [x, y], cap diameter]. Caps round for now; STOP bigger.
KEYS = [["N", [0, 25], 22], ["S", [0, -25], 22], ["W", [-25, 0], 22], ["E", [25, 0], 22],
        ["OUT", [-16, -53], 22], ["IN", [-16, -84], 22], ["STOP", [14, -68], 26]];
KNOB = [0, 60]; KNOB_D = 32;            // printed knob, gloves
CAP_TOP = 13.0;                         // STAND-IN: cap top above the deck at rest (set by the cap design)
SH_GAP = 2.0;                           // cap edge -> shroud inner wall (also the glow ring's width + margin)
SH_T = 1.6;
SH_DROP = 2.5;                          // shroud top below the cap top. Actuation 1.8 / travel 3.6: a finger pad wider
                                        // than the shroud must sink in ~1 mm to bottom the key. Brief said 1-2.
SH_H = CAP_TOP - SH_DROP;
SW_POCKET = 15.4;                       // under-plate relief so the clips can spring (square)
ENC_PANEL = 2.0;                        // deck thickness at the encoder (EC11 nut needs <= 2-3)
GLOW_T = 0.8;                           // translucent window thickness (0.6-1.0)
GLOW_ARC = 70;                          // 4 arcs of 70 deg: the 20 deg webs keep the inner disc attached
KNOB_ARC = 40;                          // knob ring arcs: 40 deg keeps the top pair off the deck's tongue groove
PIPE_C = 0.20;                          // light-pipe plug clearance per side in its window. 11-21: 0.08 was REALLY tight
                                        // (the author, PLA pipes into the PETG-GF deck). Slip fit now; a dot of CA if loose.
PIPE_LEAD = 0.6; PIPE_LEAD_C = 0.15;    // lead-in: top 0.6 of each plug stepped in a further 0.15 per side (plug 0.9 wide, tip 0.6)
PIPE_FL = 0.8;                          // pipe flange thickness, under the deck
PIPE_RECESS = 0.2;                      // plug top below the deck top

// ---------------- deck screws ----------------
M25_PILOT = 2.2; M25_CLR = 2.8; M25_HEAD = 5.2; M25_CB = 0.8;
SCR_BOSS_D = 7.0;
SCREWS = [for (s=[-1,1]) each [[s*23, 45], [s*33, 19], [s*30, -36], [s*34, -76]]];

// ---------------- cable ----------------
CBL_TOP = 9.4;                          // cable axis -> rim: the TPU boot halves are sized to it (keep, so printed boots fit)
CBL_Z = Z_W - CBL_TOP;                  // cable axis height. 11-22: follows the rim (was fixed 10.0 with a 17 cavity)
CBL_R = CABLE_OD/2 - 0.3;               // clamp bore radius: 0.6 diametral squeeze
CLAMP_Y = Y_BOT + WALL + 8.1; CLAMP_L = 7; CLAMP_SX = 8; CLAMP_W = 22; CLAMP_T = 5.0;
// 11-22 (the author): the screw wasn't clear and his M2.5 cap screws were too short. Now: M2.5 SOCKET-HEAD CAP SCREWS,
// 6-10 long, heads sunk in counterbores in the bar. Thread engagement in the saddle (bar floats ~0.6 on the cable):
// x6 -> 3.0, x8 -> 5.0, x10 -> 7.0. Pilot 10 deep below the saddle top.
CLAMP_CB_D = 5.0; CLAMP_CB = 2.6;       // M2.5 SHCS head 4.5 x 2.5
CLAMP_PILOT = 10;
NOTCH_W = CABLE_OD + 6;                 // U-notch in the end wall for the boot
NOTCH_Z0 = CBL_Z - NOTCH_W/2;
BOOT_FL = 2.5;                          // flange overhang each side of the notch
BOOT_FT = 1.6;                          // flange thickness
BOOT_L = 22; BOOT_D0 = 13; BOOT_D1 = 8.5;
BOOT_GRIP = 0.3;                        // 11-20: boot is TPU (95A) now; bore 0.3 under the cable so it grips (was +0.4 clear)
// 11-20 (the author): the boot is a TPU CLAMSHELL split on the cable axis (z = CBL_Z), so it goes on without threading the
// connector. Lower half in the wall notch, upper half held down by the deck; outside, a zip tie (or the printed C-clip)
// in a groove round the snout holds the halves shut.
BOOT_GV_T = 12;                         // groove centre: distance out from the outer flange
BOOT_GV_W = 2.8; BOOT_GV_D = 0.8;       // zip tie <= 2.5 wide
function boot_d(t) = BOOT_D0 - (BOOT_D0 - BOOT_D1)*t/BOOT_L;   // snout OD at distance t from the outer flange
BOOT_GV_DIA = boot_d(BOOT_GV_T) - 2*BOOT_GV_D;

// ---------------- module ----------------
MOD_C = [0, -6.35];                     // under the cross, long side along y. 11-20: moved -4.35 so the keeper posts
                                        // (at the holes, y 10.5) stay outside the N light-pipe flange (r 14 round N)
// 11-20: mounted components-UP (solder side down). Components-down needed ~10 mm standoffs and put the board top at
// 14 under the S switch's pin tips (14.1); the board is too long (38.5) to clear every switch body anywhere in the pod.
// Up: board top 7.2, connector top 12.6 (that end sits under the S switch, 1.5 under its pins), headers to 16.6
// (assumed along the long edges, |x| > 9.2, outside the switch bodies). The power LED now faces the deck/pipes.
MOD_STAND = REFL_T + MOD_SOLDER_H + 0.4; // solder side clears the reflector sheet by 0.4
assert(abs(MOD_STAND - (0.8 + P_pod_module_solder_h + 0.4)) < 1e-6, "CAV_H formula out of step with MOD_STAND");
echo(str("POD: cavity ", CAV_H, ", wired module top ", FLOOR + MOD_STAND + MOD_WIRED_H, " vs deck underside ", Z_W,
         ", switch wires down to ", Z_DT - SW_WIRE, ", pod thickness ", Z_DT, ", cable axis ", CBL_Z));
MOD_STAND_D = 5.5;
// 2 holes (d 2.0) only, both at the board end AWAY from the PH2.0 connector (the author 11-20). The connector end faces the
// cable end of the pod (-y), so the lead is short; the holes are at the +y end.
// NO SCREWS (the author 11-20): the tub standoffs carry pins through the holes, and a printed KEEPER (two posts + a bar)
// sits on the board over the pins; the deck's underside presses it down when the pod closes. The board is clamped at
// its hole end between standoff and keeper; the connector end is free (solder side 0.4 over the reflector).
MOD_PCB_T = P_pod_module_pcb_t;         // 1.6 (the author 11-20): sets the keeper length (0 nominal gap)
MOD_PIN_D = 1.7;                        // in the 2.0 holes
MOD_PIN_H = MOD_PCB_T + 0.7;            // pin above the standoff (0.4 tip chamfer)
KP_D = 5.0;                             // keeper post OD (round: keeps r 14.3 off the N pipe flange)
KP_BORE = 2.4;                          // over the pin tip
KP_BAR_W = 4; KP_BAR_T = 1.6;           // cross bar: top 0.2 under the pipe flanges, bottom 0.2 over the headers
MOD_HOLES = [for (sx=[-1,1]) [MOD_C[0] + sx*MOD_HX/2, MOD_C[1] + MOD_L/2 - MOD_HE]];

// ---------------- tapered dovetail on the back (pod <-> leg clamp) ----------------
// Channel cut into a thickened floor strip, open at the cable end (y = Y_BOT), closed at DT_Y1. Flanks lean 30 deg off
// vertical (prints fine back-down; the roof bridges). Width tapers 1.5 per side over the length: self-centring wedge.
DT_D = 3.0;                 // depth
DT_LEAN = 30;               // flank lean from vertical (a 60 deg dovetail)
DT_W0 = 16; DT_W1 = 13;     // width at the back face: open end / closed end
DT_LEN = 68;
DT_Y0 = Y_BOT - 1; DT_Y1 = Y_BOT + DT_LEN;
DT_SKIN = 1.2;              // floor above the channel roof
DT_STRIP = DT_W0 + 2*DT_D*tan(DT_LEAN) + 2*2.0;
// SUPERSEDED 11-21 by the test result below. Was: rail (on the clamp) NON-MATING taper (the author, 2026-11-19). Flank inset RAIL_C0 at the rail's lower end growing to
// RAIL_C1 at its top, so the rail narrows ~0.3 deg/side faster than the channel. Seated, the flanks touch only in a
// short band at the rail's lower end; above it the gap opens to RAIL_C1 - RAIL_C0 (0.3) per flank, so a full-length
// taper lock can't form. The pod settles ~4.5 mm below the modelled position (2*RAIL_C0 over the 0.044 mm/mm
// channel taper); the rail's top stays ~5.5 mm short of the closed end, so the band, not the end, carries it. A rail
// printed up to ~0.2/flank undersize just goes deeper and finally sits on the closed end, which is also fine.
// Note: where the band touches, the wedge angle is still the channel's 1.3 deg, so it holds by friction as before;
// pushing the pod down hard seats it tighter. The mismatch keeps the grip to that band, so it lifts off easily.
// 11-21 TEST RESULT (the author): the printed rail stopped 18 mm short of the closed end and wedged hard (designed: ~5.5
// short, light band contact). 12.5 mm more stop over the 0.044 mm/mm channel taper = the printed rail is ~0.28 per
// flank wider than the printed channel, relative to the model. New fit: NO WEDGE. The rail taper now matches the
// channel (constant inset), narrow enough that the rail runs in until its top end lands on the channel's closed end;
// the end carries the pod and the flanks keep RAIL_CLR clear all along. Seated, the pod sits 10 mm lower on the rail
// than modelled (the rail top was modelled 10 short of the end).
RAIL_ERR = 0.28;                                // measured: printed rail oversize per flank (from the 18 mm stop)
RAIL_CLR = 0.15;                                // flank clearance left when seated on the end
RAIL_SHIFT = 10;                                // seat travel past the modelled position (rail top -> closed end)
RAIL_C0 = RAIL_ERR + RAIL_SHIFT*(DT_W0 - DT_W1)/DT_LEN/2 + RAIL_CLR;   // 0.65 per flank
RAIL_C1 = RAIL_C0;                              // parallel to the channel: no taper lock anywhere
RAIL_CD = 0.3; RAIL_Y0 = Y_BOT + 4; RAIL_Y1 = DT_Y1 - 10;
function dt_w(y) = DT_W0 + (DT_W1 - DT_W0)*(y - Y_BOT)/DT_LEN;
// dovetail solid between y0 and y1, flank inset c at y0 (c1 at y1; default = c), depth d, base at z = 0 (narrow at
// the base)
module dt_solid(y0, y1, c=0, d=DT_D, c1=undef) {
    hull() for (y=[y0, y1]) let(cc = (y == y1 && !is_undef(c1)) ? c1 : c,
                                w = dt_w(y) - 2*cc, t = w + 2*d*tan(DT_LEAN))
        translate([0, y, 0]) rotate([90, 0, 0]) linear_extrude(0.01, center=true)
            polygon([[-w/2, -0.01], [w/2, -0.01], [t/2, d], [-t/2, d]]);
}

// ---------------- knob ----------------
// EC11 body top = Z_DT - ENC_PANEL. Bushing (+shoulder) top = body + (ENC_SHAFT_ABOVE - ENC_KNURL); shaft top = body + 20.
ENC_Z0 = Z_DT - ENC_PANEL;
BUSH_TOP = ENC_Z0 + ENC_SHAFT_ABOVE - ENC_KNURL;
SHAFT_TOP = ENC_Z0 + ENC_SHAFT_ABOVE;
KNOB_Z0 = Z_DT + 3.5;       // washer + nut top ~ Z_DT + 2.5; 1.0 above it (push travel 0.5)
KNOB_H = SHAFT_TOP + 1.5 - KNOB_Z0;
KNOB_BORE = 5.9;            // press on the knurl (the slotted shaft springs); try 5.8 / 6.0 if it's off
KNOB_FLUTES = 24;

// ---------------- leg clamp ----------------
LEG_WALL = 4.0;             // ring wall
LEG_GAP = 2.0;              // gap between the halves: what the screws squeeze up
// 11-22 (the author): line the clamp with 1 mm foam to protect the leg's finish. The bore is the leg + foam, with the foam
// pre-squeezed 0.2 per side; the 2.0 gap between the halves then squeezes it further. Was bore = LEG_D.
LEG_FOAM = 1.0; LEG_FOAM_SQ = 0.2;
LEG_BORE = LEG_D + 2*(LEG_FOAM - LEG_FOAM_SQ);   // 31.6
LEG_RO = LEG_BORE/2 + LEG_WALL;                  // ring outside radius
LEG_ZC = -LEG_RO;                   // leg axis below the pod's back face (z = 0) when hung
EAR_W = 10; EAR_A = 7.0; EAR_B = 4.0;   // ear reach (11-22: 9 -> 10, screws 1 further out); ear thickness half A (insert) / half B (head side)
EAR_X = LEG_BORE/2 + EAR_W - 4.5;   // screw axis from the leg axis (4.5 in from the ear's outer edge)
// 11-22 (the author): the M3 socket heads on half B hit the ring's curve. Spot-face under each: a flat-bottomed Ø HEAD_CB
// pocket up to the ear's underside, cut through the ring's bulge.
M3_HEAD_CB = 6.6;                   // M3 SHCS head 5.5 + clearance
// 11-21: half A takes M3 heat-set inserts (was thread-forming), pressed into the gap face of each ear. Pocket as the
// case bosses (the author's inserts 3.48 body / 4.10 knurl): Ø3.7 x 5.8 + 0.6 lead-in, then a Ø2.8 tip relief to 0.6
// short of the outer face so an M3 x 10 (4 + 2 through half B) never bottoms even with the gap squeezed shut.
CL_IN_D = 3.7; CL_IN_L = 5.8;
M3_PILOT = 2.8; M3_CLR = 3.4;
EAR_Y = [-14, 14];          // screw positions along the leg, from the clamp middle

// ---------------- helpers ----------------
// Convex slab of outline(off) from z0 to z1 with a quarter-round rb at the bottom edge and rt at the top edge.
// tear = true: the bottom round keeps only its upper half (45..90 deg) and runs a 45 deg chamfer down to the bed
// (inset 0.586 rb there instead of rb), so it prints without supports.
module rslab(z0, z1, rb=0, rt=0, off=0, n=8, tear=false) {
    hull() {
        if (rb > 0 && tear) translate([0, 0, z0]) linear_extrude(0.01) outline(off - rb*(2 - sqrt(2)));
        for (i=[0:n]) let(a = 90*i/n) {
            if (rb > 0 && !(tear && a < 45)) translate([0, 0, z0 + rb*(1-cos(a))])
                linear_extrude(0.01) outline(off - rb*(1-sin(a)));
            if (rt > 0) translate([0, 0, z1 - rt*(1-cos(a)) - 0.01])
                linear_extrude(0.01) outline(off - rt*(1-sin(a)));
        }
        if (rb == 0) translate([0, 0, z0]) linear_extrude(0.01) outline(off);
        if (rt == 0) translate([0, 0, z1 - 0.01]) linear_extrude(0.01) outline(off);
    }
}

function sh_ri(d) = d/2 + SH_GAP;
module glow_ring_2d(d) {
    for (k=[0:3]) arc2d(d/2 + 0.4, sh_ri(d) - 0.3, 45 + k*90 - GLOW_ARC/2, 45 + k*90 + GLOW_ARC/2);
}
module knob_ring_2d() {
    for (k=[0:3]) arc2d(KNOB_D/2 + 1.0, KNOB_D/2 + 2.4, 45 + k*90 - KNOB_ARC/2, 45 + k*90 + KNOB_ARC/2);
}

// ================= tub =================
module tub_body() {
    difference() {
        union() {
            difference() {
                rslab(0, Z_W, rb=RB, tear=RB_TEAR);
                rslab(FLOOR, Z_W + 1, rb=RB - WALL, off=-WALL);       // concentric inner round -> even 2.4 wall
            }
            // rim tongue on the inner half of the wall
            translate([0, 0, Z_W - 0.01]) linear_extrude(TONG_H + 0.01)
                difference() { outline(-(WALL - TONG_W)); outline(-WALL); }
            // deck screw bosses (clipped to the outer skin)
            intersection() {
                for (p=SCREWS) translate([p[0], p[1], 0]) cylinder(d=SCR_BOSS_D, h=Z_W, $fn=40);
                rslab(0, Z_W, rb=RB, off=-0.6, tear=RB_TEAR);
            }
            // module standoffs
            for (p=MOD_HOLES) if (MOD_HX > 0)
                translate([p[0], p[1], 0]) cylinder(d=MOD_STAND_D, h=FLOOR + MOD_STAND, $fn=32);
            for (p=MOD_HOLES) if (MOD_HX > 0) translate([p[0], p[1], FLOOR + MOD_STAND - 0.01]) {   // locating pins
                cylinder(d=MOD_PIN_D, h=MOD_PIN_H - 0.4 + 0.01, $fn=20);
                translate([0, 0, MOD_PIN_H - 0.4]) cylinder(d1=MOD_PIN_D, d2=MOD_PIN_D - 0.8, h=0.4, $fn=20);
            }
            if (SOCKET_D == 0) clamp_saddle();
            // thickened strip over the dovetail channel
            intersection() {
                translate([-DT_STRIP/2, Y_BOT, 0]) cube([DT_STRIP, DT_LEN + 2.5, DT_D + DT_SKIN]);
                rslab(0, Z_W, rb=RB, off=-0.6, tear=RB_TEAR);
            }
        }
        dt_solid(DT_Y0, DT_Y1);
        for (p=SCREWS) translate([p[0], p[1], Z_W - 9]) cylinder(d=M25_PILOT, h=10, $fn=24);
        if (SOCKET_D == 0) {
            // U-notch through the end wall; the boot fills it up to the rim
            translate([0, Y_BOT + WALL/2, 0]) {
                translate([-NOTCH_W/2, -WALL, CBL_Z]) cube([NOTCH_W, 2*WALL, Z_W + TONG_H]);
                translate([0, -WALL, CBL_Z]) rotate([-90, 0, 0]) cylinder(d=NOTCH_W, h=2*WALL, $fn=48);
            }
            // tongue gap above the notch: the boot carries its own piece
            translate([-NOTCH_W/2 - BOOT_FL, Y_BOT - 1, Z_W - 0.5]) cube([NOTCH_W + 2*BOOT_FL, WALL + 4, 3]);
            // clamp pilots
            for (s=[-1,1]) translate([s*CLAMP_SX, CLAMP_Y, CBL_Z - CLAMP_PILOT]) cylinder(d=M25_PILOT, h=CLAMP_PILOT + 1, $fn=24);
        } else {
            translate([0, Y_BOT - 1, CBL_Z]) rotate([-90, 0, 0]) cylinder(d=SOCKET_D, h=WALL + 2, $fn=64);
        }
    }
}
// saddle block across the cable, groove on top (cable axis = its top face)
module clamp_saddle() {
    difference() {
        translate([-CLAMP_W/2, CLAMP_Y - CLAMP_L/2, 0]) cube([CLAMP_W, CLAMP_L, CBL_Z]);
        translate([0, CLAMP_Y - CLAMP_L, CBL_Z]) rotate([-90, 0, 0]) cylinder(r=CBL_R, h=2*CLAMP_L, $fn=40);
    }
    // grip ridges in the groove
    for (dy=[-2, 0, 2]) intersection() {
        translate([0, CLAMP_Y + dy, CBL_Z]) rotate([-90, 0, 0]) cylinder(r=CBL_R + 0.1, h=0.8, center=true, $fn=40);
        translate([0, CLAMP_Y + dy, CBL_Z - CBL_R]) cube([CBL_R, 0.8, 0.8], center=true);
    }
}
// ================= LED cradles (11-22) =================
// the author: 4 red dome LEDs round the perimeter on MCP23017 PA7, aimed AROUND the perimeter (along the wall), low on the
// floor so nothing comes near the switches, pipes, encoder or module. (A first try with 45 deg wall corbels at z 26
// was dropped: too close under the switch wiring.) Each cradle is a low saddle against the wall with a horizontal
// bore along the wall, open on top: the LED snaps in from above, its flange drops into a groove so it can't slide,
// the dome points along the wall and the leads leave the back. Right side aims toward the knob, left side toward the
// cable end, so the light circulates. Each sits just past a deck-screw boss and shines along the next clear stretch.
// Local frame: u inward from the wall (perpendicular), v along the wall in the aim direction, z up.
LED_D = 5.0;            // STAND-IN: "standard red dome" taken as 5 mm (flange 5.8 x 1.0, 8.6 long). For 3 mm: 3.0 / 3.8 / 5.3
LED_FL_D = 5.8; LED_FL_T = 1.0; LED_L = 8.6;
LED_BORE = LED_D + 0.2; // body bore
LED_SNAP = LED_D - 0.4; // top slot: 0.2 per side snap over the body
LED_U = 4.6;            // axis in from the wall (LED 2.1 off it)
LED_Z = FLOOR + REFL_T + 3.3;    // axis height: LED bottom ~0.8 over the reflector
LED_TOPZ = LED_Z + 1.6; // saddle top: wraps past the centre for the snap
LED_GV0 = 0.8;          // flange groove from the back face
LED_CL = LED_GV0 + LED_FL_T + 0.4 + 4.0;   // saddle length: back wall + flange groove + 4.0 of body held (6.2)
LED_CW = LED_U + LED_FL_D/2 + 1.6;         // saddle reach from the wall
// [wall point at the saddle's back end (x, y), wall slope dx/dy there (right-side sign), side +1 right / -1 left]
// (from outline() at WALL 2.4; recompute if the outline changes)
LED_POS = [[38.23, -31, 0.044, 1], [36.46, -71, 0.044, 1], [-36.32, 15, -0.242, -1], [-37.79, -41, 0.044, -1]];
function led_uv(p) = let(sl = p[2], n = norm([1, sl]))
    p[3] > 0 ? [[-1, sl]/n, [sl, 1]/n] : [[1, sl]/n, [sl, -1]/n];   // [u inward, v aim]
module led_place(p) {
    uv = led_uv(p);
    multmatrix([[uv[0][0], uv[1][0], 0, p[0]], [uv[0][1], uv[1][1], 0, p[1]], [0, 0, 1, 0], [0, 0, 0, 1]]) children();
}
module led_cradle_local() {
    difference() {
        translate([-2, 0, FLOOR - 0.01]) cube([LED_CW + 2, LED_CL, LED_TOPZ - FLOOR + 0.01]);
        translate([LED_U, -1, LED_Z]) rotate([-90, 0, 0]) cylinder(d=LED_BORE, h=LED_CL + 2, $fn=40);        // body bore
        translate([LED_U - LED_SNAP/2, -1, LED_Z]) cube([LED_SNAP, LED_CL + 2, 10]);                          // snap slot
        translate([LED_U, LED_GV0, LED_Z]) rotate([-90, 0, 0]) cylinder(d=LED_FL_D + 0.4, h=LED_FL_T + 0.4, $fn=40);   // flange groove
        translate([LED_U - (LED_FL_D + 0.4)/2 + 0.3, LED_GV0, LED_Z]) cube([LED_FL_D - 0.2, LED_FL_T + 0.4, 10]);
    }
}
module led_cradles() { for (p=LED_POS) led_place(p) led_cradle_local(); }
module led_cradles_2d(c=0) { for (p=LED_POS) led_place(p) translate([-2 - c, -c]) square([LED_CW + 2 + 2*c, LED_CL + 2*c]); }
echo(str("POD: LED cradles (floor, along the wall): axis z ", LED_Z, ", top z ", LED_TOPZ, ", ", LED_CL, " long, reach ",
         LED_CW, " from the wall; dome tip ", LED_GV0 + LED_FL_T + 0.4 + (LED_L - LED_FL_T) - LED_CL, " past the front"));
module tub() { tub_body(); intersection() { led_cradles(); translate([0, 0, -1]) linear_extrude(Z_W + 2) outline(-0.6); } }
// White reflector sheet: drops onto the flat floor (inside the back-edge round), holes round everything standing on it.
module reflector() {
    translate([0, 0, FLOOR]) linear_extrude(REFL_T) difference() {
        outline(-RB - REFL_C);
        for (p=SCREWS) translate(p) circle(d=SCR_BOSS_D + 2*REFL_C, $fn=40);
        for (p=MOD_HOLES) if (MOD_HX > 0)
            translate([p[0], p[1]]) circle(d=MOD_STAND_D + 2*REFL_C, $fn=32);
        translate([-DT_STRIP/2 - REFL_C, Y_BOT - 1]) square([DT_STRIP + 2*REFL_C, DT_LEN + 3.5 + REFL_C]);
        if (SOCKET_D == 0) translate([-CLAMP_W/2 - REFL_C, CLAMP_Y - CLAMP_L/2 - REFL_C])
            square([CLAMP_W + 2*REFL_C, CLAMP_L + 2*REFL_C]);
        led_cradles_2d(REFL_C);   // 11-22 LED cradles
    }
}

// ================= deck =================
// ================= module keeper (11-20) =================
// Assembled frame: from the board top (FLOOR + MOD_STAND + MOD_PCB_T) up to the deck underside (Z_W). Prints upside down
// (post tops on the bed): the bar bridges 1 mm up between the posts, the pin bores open upward. No supports.
module mod_keeper() {
    zb = FLOOR + MOD_STAND + MOD_PCB_T; zt = Z_W; zbar = Z_W - PIPE_FL - 0.2;
    difference() {
        union() {
            for (p=MOD_HOLES) translate([p[0], p[1], zb]) cylinder(d=KP_D, h=zt - zb, $fn=40);
            translate([MOD_HOLES[0][0], MOD_HOLES[0][1] - KP_BAR_W/2, zbar - KP_BAR_T]) cube([MOD_HX, KP_BAR_W, KP_BAR_T]);
        }
        for (p=MOD_HOLES) translate([p[0], p[1], zb - 0.01]) {
            cylinder(d=KP_BORE, h=MOD_PIN_H - MOD_PCB_T + 0.6, $fn=20);
            cylinder(d1=KP_BORE + 0.8, d2=KP_BORE, h=0.4, $fn=20);
        }
    }
}

module deck_body() {
    difference() {
        union() {
            rslab(Z_W, Z_DT, rt=RT);
            for (k=KEYS) translate([k[1][0], k[1][1], Z_DT - 0.01])
                difference() {
                    cylinder(r=sh_ri(k[2]) + SH_T, h=SH_H + 0.01, $fn=72);
                    cylinder(r=sh_ri(k[2]), h=SH_H + 1, $fn=72);
                }
        }
        // switches: 14.0 cutout through, clip relief from below leaves a SW_PT ledge
        for (k=KEYS) translate([k[1][0], k[1][1], 0]) {
            translate([-SW_CUT/2, -SW_CUT/2, Z_W - 1]) cube([SW_CUT, SW_CUT, DECK_T + 2]);
            translate([-SW_POCKET/2, -SW_POCKET/2, Z_W - 1]) cube([SW_POCKET, SW_POCKET, DECK_T - SW_PT + 1]);
        }
        // encoder: bushing hole, body pocket from below to ENC_PANEL
        translate([KNOB[0], KNOB[1], 0]) {
            translate([0, 0, Z_W - 1]) cylinder(d=ENC_BUSH + 0.4, h=DECK_T + 2, $fn=40);
            translate([-(ENC_BODY + 1)/2, -(ENC_BODY + 1)/2, Z_W - 1]) cube([ENC_BODY + 1, ENC_BODY + 1, DECK_T - ENC_PANEL + 1]);
            if (!is_undef(ENC_TAB_R)) translate([0, ENC_TAB_R, Z_W - 1]) cube([1.6, 3.0, 2*(DECK_T - ENC_PANEL + 1)], center=true);
        }
        // screws: clearance + shallow seat
        for (p=SCREWS) translate([p[0], p[1], 0]) {
            translate([0, 0, Z_W - 1]) cylinder(d=M25_CLR, h=DECK_T + 2, $fn=24);
            translate([0, 0, Z_DT - M25_CB]) cylinder(d=M25_HEAD + 0.4, h=M25_CB + 1, $fn=32);
        }
        // groove for the rim tongue
        translate([0, 0, Z_W - 0.01]) linear_extrude(TONG_H + 0.4)
            difference() { outline(-(WALL - TONG_W - TONG_C)); outline(-(WALL + TONG_C)); }
        // glow windows: through the deck (the translucent part fills the bottom GLOW_T)
        translate([0, 0, Z_W - 0.01]) linear_extrude(DECK_T + 0.02) glow_2d();
    }
}
module glow_2d() {
    for (k=KEYS) translate(k[1]) glow_ring_2d(k[2]);
    translate(KNOB) knob_ring_2d();
}
module deck() { deck_body(); }

// ================= light pipes (translucent, separate prints) =================
// One ring per control: flange annulus under the deck (clear of the clip pocket / encoder pocket and inside the tub
// wall), 4 arc plugs up through the windows. Light from the cavity enters the flange's underside.
SW_POCKET_R = SW_POCKET/sqrt(2);        // clip-pocket corner radius
module pipe(c, win_2d_ri, fl_ri, fl_ro) {
    translate([c[0], c[1], Z_W - PIPE_FL]) {
        linear_extrude(PIPE_FL) intersection() {
            difference() { circle(r=fl_ro, $fn=96); circle(r=fl_ri, $fn=96); }
            translate(-c) outline(-WALL - 0.4);
        }
        linear_extrude(PIPE_FL + DECK_T - PIPE_RECESS - PIPE_LEAD + 0.01) offset(delta=-PIPE_C) children();
        translate([0, 0, PIPE_FL + DECK_T - PIPE_RECESS - PIPE_LEAD])
            linear_extrude(PIPE_LEAD) offset(delta=-PIPE_C - PIPE_LEAD_C) children();
    }
}
module key_pipe(k) { pipe(k[1], 0, SW_POCKET_R + 0.2, sh_ri(k[2]) + 1.0) glow_ring_2d(k[2]); }
module knob_pipe() { pipe(KNOB, 0, KNOB_D/2 - 0.5, KNOB_D/2 + 3.4) knob_ring_2d(); }
module pipes() { for (k=KEYS) key_pipe(k); knob_pipe(); }

// ================= boot (bend relief) =================
// Assembled frame. Key fills the notch from its bottom up to the rim + tongue; flanges grip the wall both sides.
// clamshell halves (assembled frame): top = above the cable axis, held by the deck
module boot_half(top=true) {
    intersection() { boot(); translate([-50, Y_BOT - 60, top ? CBL_Z : CBL_Z - 50]) cube([100, 100, 50]); }
}
// optional printed C-clip for the snout groove (PETG): snaps on from the side instead of a zip tie
module boot_clip() {
    ri = BOOT_GV_DIA/2 + 0.1; ro = ri + 1.6;
    difference() {
        cylinder(r=ro, h=BOOT_GV_W - 0.3, $fn=64);
        translate([0, 0, -1]) cylinder(r=ri, h=BOOT_GV_W + 2, $fn=64);
        translate([0, 0, -1]) linear_extrude(BOOT_GV_W + 2) polygon([[0, 0], [ro + 2, -(ri*0.78 + 1.5)], [ro + 2, ri*0.78 + 1.5]]);
    }
}

module boot() {
    y_in = Y_BOT + WALL; y_out = Y_BOT;
    difference() {
        union() {
            // key in the notch
            hull() {
                translate([-NOTCH_W/2 + 0.15, y_out, CBL_Z]) cube([NOTCH_W - 0.3, WALL, Z_W - CBL_Z]);
                translate([0, y_out, CBL_Z]) rotate([-90, 0, 0]) cylinder(d=NOTCH_W - 0.3, h=WALL, $fn=48);
            }
            // flanges (inner and outer)
            for (y=[y_in, y_out - BOOT_FT]) intersection() {
                hull() {
                    translate([-NOTCH_W/2 - BOOT_FL, y, CBL_Z]) cube([NOTCH_W + 2*BOOT_FL, BOOT_FT, Z_W - CBL_Z]);
                    translate([0, y, CBL_Z]) rotate([-90, 0, 0]) cylinder(d=NOTCH_W + 2*BOOT_FL, h=BOOT_FT, $fn=48);
                }
                // 11-20: the inner flange stops above the floor fillet (r RB - WALL) and the dovetail strip
                translate([-50, y - 1, y == y_in ? FLOOR + (RB - WALL) + 0.2 : -10]) cube([100, BOOT_FT + 2, 50]);
            }
            // 11-20: fill the tub's wall-top gap (0.5) over the flange width, plus a tongue piece like the tub's rim tongue
            // (the deck's groove takes it). Was: the whole key ran 1.2 up into the deck.
            translate([-NOTCH_W/2 - BOOT_FL, y_out, Z_W - 0.5]) cube([NOTCH_W + 2*BOOT_FL, WALL, 0.5]);
            translate([-NOTCH_W/2 - BOOT_FL, y_in - TONG_W, Z_W - 0.01]) cube([NOTCH_W + 2*BOOT_FL, TONG_W, TONG_H + 0.01]);
            // snout
            translate([0, y_out - BOOT_FT + 0.01, CBL_Z]) rotate([90, 0, 0]) cylinder(d1=BOOT_D0, d2=BOOT_D1, h=BOOT_L, $fn=48);
        }
        translate([0, y_in + 5, CBL_Z]) rotate([90, 0, 0]) cylinder(d=CABLE_OD - BOOT_GRIP, h=BOOT_L + BOOT_FT + WALL + 10, $fn=40);
        translate([0, y_out - BOOT_FT - BOOT_L + 0.6, CBL_Z]) rotate([90, 0, 0]) cylinder(d1=CABLE_OD - BOOT_GRIP, d2=CABLE_OD + 2, h=0.61, $fn=40);
        translate([0, y_out - BOOT_FT - BOOT_GV_T + BOOT_GV_W/2, CBL_Z]) rotate([90, 0, 0]) difference() {   // zip-tie groove
            cylinder(d=BOOT_D0 + 1, h=BOOT_GV_W, $fn=48);
            translate([0, 0, -1]) cylinder(d=BOOT_GV_DIA, h=BOOT_GV_W + 2, $fn=48);
        }
    }
}

// ================= clamp bar =================
module clamp_bar() {
    difference() {
        translate([-CLAMP_W/2, CLAMP_Y - CLAMP_L/2, CBL_Z]) cube([CLAMP_W, CLAMP_L, CLAMP_T]);
        translate([0, CLAMP_Y - CLAMP_L, CBL_Z]) rotate([-90, 0, 0]) cylinder(r=CBL_R, h=2*CLAMP_L, $fn=40);
        for (s=[-1,1]) translate([s*CLAMP_SX, CLAMP_Y, CBL_Z - 1]) cylinder(d=M25_CLR, h=CLAMP_T + 2, $fn=24);
        for (s=[-1,1]) translate([s*CLAMP_SX, CLAMP_Y, CBL_Z + CLAMP_T - CLAMP_CB]) cylinder(d=CLAMP_CB_D, h=CLAMP_CB + 1, $fn=32);
    }
}

// ================= knob =================
module knob(dish=true, groove=true) {   // 11-21: two-colour version (pod_caps) has a flat top, no groove
    translate([KNOB[0], KNOB[1], KNOB_Z0]) difference() {
        union() {
            cylinder(d=KNOB_D - 3, h=KNOB_H, $fn=96);
            for (k=[0:KNOB_FLUTES-1]) rotate(k*360/KNOB_FLUTES)          // grip ribs, eased at the top
                hull() {
                    translate([KNOB_D/2 - 1.2, 0, 0]) cylinder(d=2.4, h=KNOB_H - 1.5, $fn=16);
                    translate([KNOB_D/2 - 2.2, 0, 0]) cylinder(d=2.4, h=KNOB_H, $fn=16);
                }
        }
        translate([0, 0, -0.01]) cylinder(d=ENC_BUSH + 2.5, h=BUSH_TOP + 1.0 - KNOB_Z0, $fn=48);   // clears the bushing
        translate([0, 0, -0.01]) cylinder(d=KNOB_BORE, h=SHAFT_TOP + 0.3 - KNOB_Z0, $fn=40);
        translate([0, 0, BUSH_TOP + 1.0 - KNOB_Z0 - 0.01]) cylinder(d1=KNOB_BORE + 1.0, d2=KNOB_BORE, h=0.5, $fn=40);
        if (groove) translate([0, KNOB_D/4, KNOB_H]) cube([1.6, KNOB_D/2, 1.6], center=true);    // pointer groove
        if (dish) translate([0, 0, KNOB_H + 60 - 1.0]) sphere(r=60, $fn=96);                    // shallow thumb dish
    }
}

// ================= leg clamp =================
// Pod frame, as fitted with the pod hung on it. Leg along y at z = LEG_ZC. Half A on top (rail side).
CL_Y0 = RAIL_Y0; CL_Y1 = RAIL_Y1; CL_YM = (CL_Y0 + CL_Y1)/2;
module leg_ring(zlo, zhi, y1=CL_Y1) {
    intersection() {
        difference() {
            hull() {
                translate([0, CL_Y0, LEG_ZC]) rotate([-90, 0, 0]) cylinder(r=LEG_RO, h=y1 - CL_Y0, $fn=96);
                translate([-(dt_w(CL_Y0)/2 + 4), CL_Y0, -0.01]) cube([dt_w(CL_Y0) + 8, y1 - CL_Y0, 0.01]);
            }
            translate([0, CL_Y0 - 1, LEG_ZC]) rotate([-90, 0, 0]) cylinder(d=LEG_BORE, h=y1 - CL_Y0 + 2, $fn=96);
        }
        translate([-100, CL_Y0 - 1, zlo]) cube([200, y1 - CL_Y0 + 2, zhi - zlo]);
    }
}
module leg_clamp_a() {
    z0 = LEG_ZC + LEG_GAP/2;
    difference() {
        union() {
            leg_ring(z0, 0);
            for (sx=[-1,1]) translate([sx > 0 ? LEG_BORE/2 : -LEG_BORE/2 - EAR_W, CL_Y0, z0])
                cube([EAR_W, CL_Y1 - CL_Y0, EAR_A]);
            dt_solid(RAIL_Y0, RAIL_Y1, c=RAIL_C0, d=DT_D - RAIL_CD, c1=RAIL_C1);
        }
        for (sx=[-1,1], ey=EAR_Y) translate([sx*EAR_X, CL_YM + ey, z0 - 0.01]) {   // M3 heat-set
            cylinder(d=CL_IN_D, h=CL_IN_L + 0.01, $fn=32);
            cylinder(d1=CL_IN_D + 1.2, d2=CL_IN_D, h=0.6, $fn=32);
            cylinder(d=M3_PILOT, h=EAR_A - 0.6, $fn=24);
        }
        translate([0, CL_Y0 - 1, LEG_ZC]) rotate([-90, 0, 0]) cylinder(d=LEG_BORE, h=CL_Y1 - CL_Y0 + 2, $fn=96);
    }
}
module leg_clamp_b() {
    z1 = LEG_ZC - LEG_GAP/2;
    difference() {
        union() {
            leg_ring(LEG_ZC - LEG_RO - 1, z1);
            for (sx=[-1,1]) translate([sx > 0 ? LEG_BORE/2 : -LEG_BORE/2 - EAR_W, CL_Y0, z1 - EAR_B])
                cube([EAR_W, CL_Y1 - CL_Y0, EAR_B]);
        }
        for (sx=[-1,1], ey=EAR_Y) translate([sx*EAR_X, CL_YM + ey, z1 - EAR_B - 1])
            cylinder(d=M3_CLR, h=EAR_B + 2, $fn=24);
        for (sx=[-1,1], ey=EAR_Y) translate([sx*EAR_X, CL_YM + ey, z1 - EAR_B - 20])     // head spot-face
            cylinder(d=M3_HEAD_CB, h=20 + 0.01, $fn=40);
        translate([0, CL_Y0 - 1, LEG_ZC]) rotate([-90, 0, 0]) cylinder(d=LEG_BORE, h=CL_Y1 - CL_Y0 + 2, $fn=96);
    }
}
module ctx_leg() {
    color("silver", 0.6) translate([0, CL_Y0 - 60, LEG_ZC]) rotate([-90, 0, 0]) cylinder(d=LEG_D - 0.2, h=CL_Y1 - CL_Y0 + 120, $fn=64);
}

// ================= context dummies =================
module ctx_switch(k) {      // Kailh Box above/below the plate + a round cap placeholder
    translate([k[1][0], k[1][1], Z_DT]) {
        color("dimgray") translate([-7.8, -7.8, 0]) cube([15.6, 15.6, 6.6]);
        color("dimgray") translate([-7, -7, -SW_BELOW]) cube([14, 14, SW_BELOW]);
        color(k[0]=="STOP" ? "firebrick" : "gainsboro") translate([0, 0, CAP_TOP - 6]) cylinder(d=k[2], h=6, $fn=48);
    }
}
module ctx_encoder() {
    translate([KNOB[0], KNOB[1], Z_DT - ENC_PANEL]) {
        color("silver") translate([-ENC_BODY/2, -ENC_BODY/2, -6.5]) cube([ENC_BODY, ENC_BODY, 6.5]);
        color("silver") translate([0, 0, -11.5]) cube([ENC_BODY, 2, 5], center=true);
        color("silver") cylinder(d=ENC_BUSH, h=7, $fn=24);
    }
}
module ctx_module() {   // components UP. Board + 2 holes; underside protrusions; header rows (STAND-IN: along the long
                        // edges, 2.5 wide, stopping 4 short of the hole end); PH2.0 connector (STAND-IN 8 x 6) at the -y end
    zb = FLOOR + MOD_STAND; zt = zb + MOD_PCB_T;
    x0 = MOD_C[0] - MOD_W/2; y0 = MOD_C[1] - MOD_L/2;
    color("royalblue") difference() {
        translate([x0, y0, zb]) cube([MOD_W, MOD_L, MOD_PCB_T]);
        for (p=MOD_HOLES) translate([p[0], p[1], zb - 1]) cylinder(d=2.0, h=MOD_PCB_T + 2, $fn=20);
    }
    color("navy") difference() {
        translate([x0 + 1, y0 + 1, zb - MOD_SOLDER_H]) cube([MOD_W - 2, MOD_L - 2, MOD_SOLDER_H]);
        for (p=MOD_HOLES) translate([p[0], p[1], zb - MOD_SOLDER_H - 1]) cylinder(r=3.5, h=MOD_SOLDER_H + 2, $fn=32);
    }
    color("black") for (sx=[-1,1]) translate([sx > 0 ? x0 + MOD_W - 2.5 : x0, y0 + 1, zt]) cube([2.5, MOD_L - 1 - MOD_HE - 4, MOD_CH]);
    color("white") translate([MOD_C[0] - 4, y0, zt]) cube([8, 6, MOD_CONN_H]);
}
module ctx_cable() {
    color("black") translate([0, CLAMP_Y + CLAMP_L, CBL_Z]) rotate([90, 0, 0]) cylinder(d=CABLE_OD, h=60, $fn=24);
}

// checks
echo(str("POD: outline ", 2*(C_MID[0] + R_MID), " x ", Y_TOP - Y_BOT, " x ", Z_DT, " (+ shrouds ", SH_H, ", knob)"));
echo(str("POD: knob ", KNOB_Z0 - Z_DT, " .. ", KNOB_Z0 + KNOB_H - Z_DT, " above the deck; bore on ", SHAFT_TOP - BUSH_TOP - 1.0, " of the knurl"));
echo(str("POD: dovetail ", DT_W0, " -> ", DT_W1, " over ", DT_LEN, " (", atan((DT_W0 - DT_W1)/2/DT_LEN), " deg/side); rail ",
         RAIL_Y1 - RAIL_Y0, " long; leg axis ", -LEG_ZC, " behind the back face"));
echo(str("POD: under-plate depth ", Z_DT - FLOOR, " (switch ", SW_BELOW, "), module top at z ", FLOOR + MOD_STAND + 1.6,
         ", switch bottoms at z ", Z_DT - SW_BELOW));
