// Focuser v2 ("wrap-around"): shared strut stop for camera and eyepieces.
// include <params.scad> and <common.scad> first.
//
// Frame: z = 0 at the boss TIP, +z out of the tube. Noon (+Y) = open end of the scope,
// 9 o'clock (-X) = motor side (more room), 3 o'clock (+X) = finder side. t = focus travel (0..8).
//
//  stator (PETG, fixed)  : plug threaded into the boss (existing 44.7x2 thread), 3 mm lip over the tip,
//                          cup wrapping the boss OD (tapered bore 49.1->50.4) with external Tr58x2.
//  nut (PETG, rotates)   : runs on the cup thread around the boss, spur teeth m1 z72 (OD 74). Moves with t.
//  drawtube (ASA)        : inner tube guided on 2 O-rings inside the plug (keyed), crown above the tip with a
//                          pocket for the camera ring / eyepiece insert, skirt down to a swivel in the nut top.
//  camera ring (metal)   : SVBONY M42 ring, screwed to the 705C; held in the crown by 3 M4 screws on its groove.
//  eyepiece insert (ASA) : same outside profile as the ring, 1.25" bore + brass split band + 3 M4 thumbscrews.
//  motor frame (PETG)    : clamps the cup's plain bottom band; 28BYJ-48 below, 19 mm pinion with top journal.

$fn = 96;

// ---------------------------------------------------------------- measured inputs
BT_MAJ = P_focuser_bushing_outer_major;  BT_P = P_focuser_bushing_outer_pitch;
BOSS_OD_TOP = P_focuser_boss_od_top;     BOSS_OD_BASE = P_focuser_boss_od_base;
BOSS_PLAIN = need(P_focuser_boss_exposed_len, 33, "focuser.boss_exposed_len");
BOSS_BORE_D = P_focuser_boss_bore_depth;
OR_ID = P_focuser_oring_id; OR_CS = P_focuser_oring_cs;
BAND_H = P_focuser_band_h;  BAND_GD = need(P_focuser_band_groove_d, 33.4, "focuser.band_groove_d");
INS_H = P_hardware_m4_insert_hole; INS_D = P_hardware_m4_insert_depth;
// SVBONY M42 ring (camera end first), caliper 2026-11-08
RING_BIG_D = 46.06; RING_BIG_H = 9.24;     // camera face -> start of catch groove
RING_GROOVE_D = 39.72; RING_GROOVE_W = 7.25;
RING_TAIL_D = 42.11; RING_H = 20.07;
RING_TAIL_H = RING_H - RING_BIG_H - RING_GROOVE_W;   // 3.58
RING_M42_MINOR = 41.2; RING_TAIL_BORE = 35.07;

// ---------------------------------------------------------------- design choices
TRAVEL = 8;
BARREL_BORE = 31.85;
PLUG_L = 20;                       // stator thread engagement in the boss (boss has 38.85 of thread)
LIP_T = 3;
CUP_L = 30;                        // <= BOSS_PLAIN (33)
CUP_TH_MAJ = 58; CUP_TH_P = 2; CUP_TH_D = 0.8;   // 45-deg flanks: prints without supports
NUT_CLR = 0.20; NUT_AX = 0.12;
LIP_R = CUP_TH_MAJ/2 - CUP_TH_D - 0.05;   // v2.3c: 28.15 < nut crest r 28.4 -> nut passes over the lip; still covers the boss tip (r ~24.6)
STOP_P = [34.5, -9];                        // v2.3c overtravel stop: arm tab over the nut teeth (frame coords), clear of the pinion   // v2.3 PETG: 0.15 was very tight. NUT_AX widens the nut groove axially: the 10-deg flank got only ~0.03 mm from radial clearance alone
NUT_PHASE = 1.0;   // v2.3 fix: model phase was half a pitch off (cosmetic: views/interference only). 1.0 = preloaded flank in contact                                       // radial clearance in the nut (tune with coupon)
CUP_TH_Z1 = 0; CUP_TH_Z0 = -22;   // v2.3: thread runs up to the lip (taller nut)   // cup thread zone; -30..-22 plain band for the motor frame clamp
NUT_H = 11; NUT_Z0 = -20;   // v2.3: 9 -> 11 (snap-ring groove above 3+ turns of thread)           // at t = 0
GEAR_M = 1; GEAR_Z = 72; PIN_Z = 12;
CD = GEAR_M*(GEAR_Z + PIN_Z)/2;    // 42
MOTOR_ANG = 180;                   // 9 o'clock
CROWN_Z0 = LIP_T + 0.5; CROWN_OD = 51;   // v2.2: 54 -> 51 (rim = camera seat, 2.27 wall over the ring band)
POCKET_D = RING_TAIL_D + 0.3;
// v2.1 (2026-11-09): drawtube prints CROWN DOWN. The camera face sits on the crown's top rim (first layer = flattest
// face); the ring hangs free in the pocket. Below the ring, a 45-deg internal cone joins pocket -> tube bore (no floor,
// no bridge). That cone sets the height: +4.2 mm vs v2.
TAIL_Z0 = CROWN_Z0 + (POCKET_D/2 - 16) + 0.5;            // ring / insert bottom (16 = tube bore radius)
POCKET_Z0 = TAIL_Z0;                                      // (old name, used by coupons)
RING_BAND_Z = TAIL_Z0 + RING_TAIL_H + RING_GROOVE_W;     // where the ring's 46 mm band starts
SEAT_Z = TAIL_Z0 + RING_H;                               // camera face = crown rim, at t = 0
CROWN_Z1 = SEAT_Z;
CATCH_Z = TAIL_Z0 + RING_TAIL_H + 0.8;                   // M4 catch screws: cone tips on the tail's TOP edge -> push down
INS_FL_T = 2;                                            // eyepiece insert flange on the rim: eyepiece seat = SEAT_Z + 2
SLOT_ANG = [90, 210, 330]; SLOT_W = 12;                  // rim slots: reach the eyepiece thumbscrews
CATCH_ANG = [30, 150, 270];
TUBE_OD = 38.0; TUBE_ID = 32; TUBE_Z0 = -28;   // v2.3b: 36 -> 38 so the tube wall carries the O-ring V grooves (1.3 mm under the apex)
TG_Z = [-17.5, -7.5];   // tube O-ring grooves at t = 0; both stay inside the bore (-20..3) over t = 0..8
OR_GW = 1.35*OR_CS; OR_SQ = 0.10;   // v2.3d: 15% -> 10% (two rings at 15% dragged too hard)   // V-groove squeeze (15%: a V wedges the ring, so less than a square groove's 20%)                                   // groove width (2.4 for -028): ~75% fill
G1_Z = -2.5; G2_Z = -17;                                 // O-ring grooves in the plug bore
SKIRT_RI = CUP_TH_MAJ/2 + 0.4; SKIRT_T = 1.2;          // v2.3b: thinner skirt -> room for a deeper snap-ring groove
SKIRT_RO = SKIRT_RI + SKIRT_T;
// Swivel. The printed v2 nut is kept: its pocket is r 32.7 x 2.8 deep (v2.1 FLANGE_RO 32.4 + 0.3, FLANGE_T 2.5 + 0.3).
// v2.3 swivel: flange held up against a printed snap ring (C-ring) in an internal groove of the nut pocket, by the
// spring preload. Flat contact (no wedge -> the ring cannot be pushed out of its groove). Floor = backstop if preload is lost.
NUT_POCKET_R = 32.7;
FLANGE_RO = 32.5; FLANGE_T = 2.4; FLANGE_CH = 0.6;       // flat flange top r 31.2..32.5, 45-deg chamfer to the skirt
// v2.3b snap ring (11/10 fit test: wants a deeper seat, more spring tension, thicker): free OD r 33.8 sits COMPRESSED
// 0.2 in a groove root r 33.6 (0.9 deep, 1.15 wall to the tooth root). Width 1.85 is the most that still clears the skirt
// (r 30.6) when squeezed to pass the pocket mouth (r 32.7). Gap 8 mm = closure needed to pass the mouth.
CR_T = 1.6; CR_RO = 34.1; CR_RI = 32.25; CR_GAP = 9.5;   // v2.3g: free OD 67.6 -> 68.2 (0.5 radial preload in the groove, was 0.2);
                                                           // gap 8 -> 9.5 so it still closes enough (2*pi*1.4 = 8.8) to pass the r 32.7 mouth.
                                                           // Seated size unchanged (r 31.75..33.6), seated gap 6.74 -> 6.36.
GR_R = 33.6; GR_H = CR_T + 0.35; GR_LAND = 0.8;          // groove root radius / height (v2.3c: +0.2 axial room), land above it
GR_Z0 = FLANGE_T + 0.25;                                 // groove bottom above the pocket floor (v2.3c: flange float 0.25)
NUT_POCKET_H = GR_Z0 + GR_H + GR_LAND;                   // 4.65
FLOOR_Z = NUT_Z0 + NUT_H - NUT_POCKET_H;                 // pocket floor at t = 0
CR_Z0 = FLOOR_Z + GR_Z0 + GR_H - CR_T;                   // ring pushed up to the groove ceiling by the preload
FLANGE_Z0 = CR_Z0 - FLANGE_T;                            // flange bottom (0.25 above the floor when preloaded)
// v2.2 swivel retainer: ring glued on the nut's top face, 45-deg lip over the flange cone -> drawtube follows the nut
// both ways in any orientation. Slides on over the crown (ID > every crown feature). RET_G = normal gap on the cone.
RET_RI = SKIRT_RO + 0.25; RET_RO = 34.3; RET_H = 1.6; RET_LIP_R = NUT_POCKET_R - 0.2; RET_G = 0.12;
CROWN_TAIL_R = POCKET_D/2 + 2.0;                         // v2.2: crown below the ring band (2 mm wall over the tail)
RIB_RO = POCKET_D/2 + INS_D + 1.5;                       // catch-screw ribs: room for the M4 insert depth
// v2.2 axial preload: SPR_N steel compression springs in blind pockets in the drawtube web, pushing on the stator lip
// top (non-rotating pair: drawtube is keyed). Pushes the drawtube out -> flange on the retainer cone, nut thread flanks
// loaded one way -> swivel play + nut thread play removed at any attitude. Spring dims are PLACEHOLDERS until measured.
SPR_N = 0; SPR_OD = 4.5;   // v2.3: springs DROPPED (O-ring drag + one-direction final approach instead); set 3 to restore SPR_R = 25.0; SPR_ANG0 = 0;     // pockets at 0/120/240 (clear of catch ribs 30/150/270)
SPR_PD = SPR_OD + 0.5;
SPR_DEPTH = min(SKIRT_RO - (SPR_R + SPR_PD/2 + 0.8) + (CROWN_Z0 + 2.5) - CROWN_Z0,   // outer wall >= 0.8 under the fillet
                12);

echo(str("LAYOUT v2: seat (camera face = eyepiece shoulder) above boss tip = ", SEAT_Z, " + t"));
echo(str("LAYOUT v2.1: shared strut stop ~ ", 21 + SEAT_Z + 3 - 26.76, " mm at t_cam = 3, t_vis = ", 3 + SEAT_Z - (SEAT_Z + INS_FL_T) + 3.47));
echo(str("LAYOUT v2: nut tip radius = ", GEAR_M*GEAR_Z/2 + GEAR_M, ", pinion reach = ", CD + GEAR_M*PIN_Z/2 + GEAR_M));

// ---------------------------------------------------------------- helpers (same as v1)
function pmod(a, b) = a - b*floor(a/b);
// P = [p, r_root, r_crest, root flat, flank 1 (axial), crest flat, (optional) flank 2] -> asymmetric (buttress) if 7 entries
function tz_r(u, P) = let(p=P[0], r0=P[1], r1=P[2], a=P[3], f=P[4], c=P[5], g=len(P) > 6 ? P[6] : P[4])
    u < a ? r0 : u < a+f ? r0 + (u-a)/f*(r1-r0) : u < a+f+c ? r1 : u < a+f+c+g ? r1 - (u-a-f-c)/g*(r1-r0) : r0;
SIMPLE = false;   // -D SIMPLE=true: threads drawn as plain cylinders (fast renders/sections)
module thread_male(P, lead, h, n=96) {
    turns = h/lead;
    if (SIMPLE) cylinder(r=(P[1]+P[2])/2, h=h); else
    linear_extrude(height=h, twist=-360*turns, slices=max(4, ceil(turns*24)), convexity=10)
        polygon([for (i=[0:n-1]) let(th=360*i/n, u=pmod(-th/360*lead, P[0]), r=tz_r(u, P)) [r*cos(th), r*sin(th)]]);
}
// Boss thread copied from FocuserCustom4.STL (the bushing that grips): RH, p 2, major 44.80, minor 42.56,
// 60-deg flanks (0.6 axial each), crest flat 0.31, root flat ~0.49. grow: + oversize on both diameters (radial).
BT_C4_MAJ = 44.80; BT_C4_MIN = 42.56;
function bt_c4(grow=0) = [2, BT_C4_MIN/2 + grow, BT_C4_MAJ/2 + grow, 0.27, 0.6, 0.31];
function v60(major, p, d) = let(f=d*tan(30), c=p/8) [p, major/2-d, major/2, p-2*f-c, f, c];
function tr30(major, p, d, grow=0) = let(f=d*tan(15), c=0.366*p) [p, major/2-d+grow, major/2+grow, p-2*f-c, f, c];
function v90(major, p, d, grow=0) = let(f=d, c=(p-2*d)*0.6) [p, major/2-d+grow, major/2+grow, p-2*f-c, f, c];  // 45-deg flanks
// v2.3 cup thread: buttress. Flank 1 (down-facing on the stator = the one the spring preload loads) at BUT_A deg from
// the radial plane -> friction factor 1/cos(BUT_A) ~1.02 vs 1.41 at 45 deg. Flank 2 (unloaded) stays 45 deg.
// Prints with no supports because the stator prints lip-down and the nut flat: the loaded flank faces UP on both.
BUT_A = 10; BUT_CREST = 0.5;
function but(major, p, d, grow=0, ax=0) = let(f=d*tan(BUT_A), g=d, c=BUT_CREST) [p, major/2-d+grow, major/2+grow, p-f-g-c-ax, f, c+2*ax, g];
function CUP_PROF(grow=0, ax=0) = but(CUP_TH_MAJ, CUP_TH_P, CUP_TH_D, grow, ax);
PA = 20;
function inv_pt(rb, t) = [rb*(cos(t*180/PI) + t*sin(t*180/PI)), rb*(sin(t*180/PI) - t*cos(t*180/PI))];
module gear2d(m, z, bl=0.1) {
    rp = m*z/2; rb = rp*cos(PA); ra = rp + m; rf = rp - 1.25*m;
    tmax = sqrt(pow(ra/rb, 2) - 1); inv_pa = tan(PA) - PA*PI/180;
    psi = (PI/(2*z) + inv_pa)*180/PI - (bl/2)/rp*180/PI;
    flank = [for (i=[0:8]) let(t=tmax*i/8, q=inv_pt(rb, t), a=atan2(q[1], q[0]), r=norm(q)) [r*cos(psi-a), r*sin(psi-a)]];
    neg = [for (k=[0:8]) [flank[k][0], -flank[k][1]]];
    pos = [for (k=[8:-1:0]) flank[k]];
    tooth = concat([[rf*cos(psi*1.1), -rf*sin(psi*1.1)]], neg, pos, [[rf*cos(psi*1.1), rf*sin(psi*1.1)]]);
    union() { circle(r=rf, $fn=z*3); for (k=[0:z-1]) rotate(k*360/z) polygon(concat([[0,0]], tooth)); }
}
function boss_r(z) = (BOSS_OD_TOP + (BOSS_OD_BASE - BOSS_OD_TOP)*(-z)/BOSS_PLAIN)/2;   // z <= 0

// ---------------------------------------------------------------- context (not printed)
// 2026-11-15: boss base = concave fillet, radius FILLET_R, tangent to the boss at z = -BOSS_PLAIN (33, measured) and
// reaching the tube top at z = -boss_face_above_tube (54.6, measured) -> R = 21.6. Calibrated against the author's knobs:
// his Ø30 knob (clamp_manual_*, CD 42.3, z -30..-40) shows ~1 mm at its side (model: 0.9-1.05); the older Ø32 v2.1
// knob (CD 42, z -30.8..-40.8) is predicted to hit by ~0.6 (it was replaced). Rotationally symmetric and solid down to
// z -75 out to the fillet's end radius: conservative at 9 o'clock, where the real fillet follows the tube down.
// The old v1 model (6 mm 45-deg flare + a guessed 52x64 housing block) is kept as boss_context_v1().
FILLET_R = need(P_focuser_boss_fillet_r, P_ota_boss_face_above_tube - BOSS_PLAIN, "focuser.boss_fillet_r");
module boss_context() {
    r0 = boss_r(-BOSS_PLAIN); cx = r0 + FILLET_R; z0 = -BOSS_PLAIN;
    arc = [for (a = [0:5:90]) [cx - FILLET_R*cos(a), z0 - FILLET_R*sin(a)]];
    difference() {
        rotate_extrude($fn=180) polygon(concat([[BT_MAJ/2 - 1.2, 0], [boss_r(0), 0]], arc,
                                               [[cx, -75], [BT_MAJ/2 - 1.2, -75]]));
        translate([0, 0, -BOSS_BORE_D]) cylinder(d=BT_MAJ - 2.4, h=BOSS_BORE_D + 1);
        translate([0, 0, -80]) cylinder(d=36, h=40);
    }
}
module boss_context_v1() {
    difference() {
        union() {
            rotate_extrude() polygon([[BT_MAJ/2 - 1.2, 0], [boss_r(0), 0], [boss_r(-BOSS_PLAIN), -BOSS_PLAIN],
                                      [boss_r(-BOSS_PLAIN) + 6, -BOSS_PLAIN - 6], [BT_MAJ/2 - 1.2, -BOSS_PLAIN - 6]]);
            translate([-26, -32, -60]) cube([52, 64, 60 - BOSS_PLAIN - 4]);       // housing block (approx)
        }
        translate([0, 0, -BOSS_BORE_D]) cylinder(d=BT_MAJ - 2.4, h=BOSS_BORE_D + 1);
        translate([0, 0, -80]) cylinder(d=36, h=40);
    }
}
// v3 body model (2026-11-15): housing walls + shroud + collar, from the shroud package (reference/shroud_printables:
// R_OUT 89.4; focuser collar = U channel, inner faces half-width 26.9-27.0 at r 95-100 from the tube axis, flaring to
// 29.5 at the shell; outer faces 33 at r 89 -> 27.5 at r 100; collar top r ~102) and the 11-09 notes (boss plain 33 mm
// from 10 to 2 o'clock, 15+ mm more at 9 / 3 / 6). Tube axis at z = -(54.6 + 89.4), i.e. boss_face_above_tube taken to
// the shroud surface (conservative; to the steel tube it would be 3 mm lower). HOUSING_W = 26.5 at knob height: tuned to
// the author's ~1 mm knob gap; consistent with the collar's 26.9-27.0.
// 2026-11-15 the author's readings: M2 housing 55.3 wide ~40 below the tip -> HOUSING_W 27.65; M3 side wall starts 35.5 below
// the tip; M1 42.3 = top of the shroud collar (model 42.0); M5 22.8 clear below the knob bottom at r 33.3 (model 21.5).
SHROUD_R = 89.4; R_TIP = P_ota_boss_face_above_tube + SHROUD_R; HOUSING_W = 27.65; HOUSING_Z0 = 35.5;
COLLAR_TOP = 42.3;   // M1: printed shroud collar top below the boss tip; its inner face hugs the boss base (HOUSING_W)
module scope_context_v3() {
    translate([0, 0, -R_TIP]) rotate([90, 0, 0]) cylinder(r=SHROUD_R, h=300, center=true, $fn=360);   // shroud (solid)
    intersection() {
        translate([0, 0, -R_TIP]) rotate([90, 0, 0]) cylinder(r=R_TIP, h=300, center=true, $fn=360);    // keep above axis
        union() {
            translate([-HOUSING_W, 0, -R_TIP]) cube([2*HOUSING_W, 150, R_TIP - HOUSING_Z0]);              // housing toward noon
            translate([0, 0, -R_TIP]) cylinder(r=HOUSING_W, h=R_TIP - HOUSING_Z0 - 15, $fn=96);           // round end (6 o'clock side)
            for (s = [-1, 1]) mirror([s < 0 ? 1 : 0, 0, 0])                                                // collar walls
                translate([0, 150, 0]) rotate([90, 0, 0]) linear_extrude(180)
                    polygon([[HOUSING_W, -R_TIP + 80], [33.5, -R_TIP + 80], [33.0, -R_TIP + 89], [HOUSING_W + 1.0, -COLLAR_TOP - 2],
                             [HOUSING_W, -COLLAR_TOP]]);
        }
    }
}
// the author's Ø30 x 10 knob on his clamp_manual_frame (hole at CD 42.3; collar 7 + plate 3, top flush with PLATE_Z1;
// Ø6 stem 7.5 long through plate + Ø12 boss -> knob z -30..-40). grow = test envelope for the calibration.
module steve_knob(grow=0) { rotate(MOTOR_ANG) translate([42.3, 0, -40 - grow]) cylinder(r=15 + grow, h=10 + grow, $fn=96); }
module tube_context() {   // scope tube: axis along Y, boss tip 54.6 above its surface
    R = P_ota_tube_od/2;
    translate([0, 0, -P_ota_boss_face_above_tube - R]) rotate([90, 0, 0])
        difference() { cylinder(r=R, h=220, center=true, $fn=180); cylinder(r=R - 1, h=222, center=true, $fn=180); }
}
module camera_dummy(t=0) {   // SV705C envelope (diameter assumed 62)
    translate([0, 0, SEAT_Z + t]) { cylinder(d=62, h=38); translate([0,0,-4]) cylinder(d=41.5, h=4); }
}
module eyepiece_dummy(t=0) {  // X-Cel LX: 45 mm body, 31.75 x 25 barrel
    translate([0, 0, SEAT_Z + INS_FL_T + t]) { cylinder(d=45, h=60); translate([0,0,-25]) cylinder(d=31.75, h=25); }
}

// ---------------------------------------------------------------- printed / metal parts
PLUG_RI = BT_C4_MAJ/2 + 0.05;    // inner edge of the boss-wall pocket (just outside the plug crests)
module stator() {
    difference() {
        union() {
            difference() {      // lip + neck + cup + clamp band, hollow inside the plug crest radius below the lip
                union() {
                    cylinder(r=LIP_R, h=LIP_T);                                                   // lip (v2.3c: narrowed, nut drops on from the top)
                    translate([0, 0, CUP_TH_Z1]) cylinder(r=LIP_R, h=-CUP_TH_Z1 + 0.01);           // plain neck
                    translate([0, 0, CUP_TH_Z0]) thread_male(CUP_PROF(0), CUP_TH_P, CUP_TH_Z1 - CUP_TH_Z0);
                    translate([0, 0, -CUP_L]) cylinder(r=CUP_TH_MAJ/2 - CUP_TH_D, h=CUP_L + CUP_TH_Z0 + 0.01); // clamp band
                }
                translate([0, 0, -CUP_L - 1]) cylinder(r=PLUG_RI, h=CUP_L + 1);
                // boss wall pocket (tapered, 0.15 radial clearance)
                rotate_extrude() polygon([[PLUG_RI - 0.01, 0.01], [boss_r(0) + 0.15, 0.01],
                                          [boss_r(-CUP_L) + 0.15, -CUP_L - 0.01], [PLUG_RI - 0.01, -CUP_L - 0.01]]);
            }
            translate([0, 0, -PLUG_L]) thread_male(bt_c4(0), 2, PLUG_L + 0.01);           // plug: Custom4 thread
        }
        // inner-tube bore + O-ring grooves + key slot
        translate([0, 0, -PLUG_L - 1]) cylinder(d=TUBE_OD + 0.4, h=PLUG_L + LIP_T + 2);
        // v2.3b (the author): O-rings moved ONTO the drawtube tube (V grooves cut through the key rib), so the bore is plain
        // apart from the key slot; the ring at the rib simply rides inside the slot. Entry chamfer eases the rings in.
        rotate(90) translate([0, -1.7, -PLUG_L - 1]) cube([TUBE_OD/2 + 1.4, 3.4, PLUG_L + LIP_T + 2]);   // key slot
        translate([0, 0, LIP_T - 1.0]) cylinder(r1=TUBE_OD/2 + 0.2, r2=TUBE_OD/2 + 1.2, h=1.01);       // entry chamfer
    }
}

module nut(t=0) {
    translate([0, 0, NUT_Z0 + t]) difference() {
        linear_extrude(NUT_H) gear2d(GEAR_M, GEAR_Z);
        translate([0, 0, -1 + NUT_PHASE - t - (NUT_Z0 - CUP_TH_Z0) + 2*floor((NUT_Z0 + t - 1 - CUP_TH_Z0)/2)])  // phase-matched to the cup
            thread_male(CUP_PROF(NUT_CLR, NUT_AX), CUP_TH_P, NUT_H + 4);
        for (z = [0, NUT_H]) translate([0, 0, z]) mirror([0, 0, z == 0 ? 0 : 1]) translate([0, 0, -0.01])
            cylinder(d1=CUP_TH_MAJ + 1.4, d2=CUP_TH_MAJ - 1.6, h=1.5);                // thread lead-in chamfers
        translate([0, 0, NUT_H - NUT_POCKET_H]) cylinder(r=NUT_POCKET_R, h=NUT_POCKET_H + 1);   // swivel pocket
        translate([0, 0, NUT_H - NUT_POCKET_H + GR_Z0]) cylinder(r=GR_R, h=GR_H, $fn=180);     // snap-ring groove (flat ceiling)
        translate([0, 0, NUT_H - 0.5]) cylinder(r1=NUT_POCKET_R, r2=NUT_POCKET_R + 0.5, h=0.51, $fn=180);  // v2.3c mouth chamfer: squeezes the ring as it goes in
    }
}

module drawtube(t=0) {
    FZ1 = FLANGE_Z0 + FLANGE_T;                 // flat flange top (bears on the snap ring)
    FIL_Z0 = CROWN_Z0 + 2.5; FIL_Z1 = FIL_Z0 + SKIRT_RO - CROWN_TAIL_R;
    BAND_Z0 = RING_BAND_Z - 1.0;                // crown steps out to CROWN_OD here (inward step when printed crown-down)
    translate([0, 0, t]) difference() {
        union() {
            rotate_extrude() polygon([                                   // skirt + flange + web + fillet + crown
                [SKIRT_RI, FLANGE_Z0], [FLANGE_RO, FLANGE_Z0], [FLANGE_RO, FZ1], [SKIRT_RO + FLANGE_CH, FZ1],
                [SKIRT_RO, FZ1 + FLANGE_CH],
                [SKIRT_RO, FIL_Z0], [CROWN_TAIL_R, FIL_Z1], [CROWN_TAIL_R, BAND_Z0], [CROWN_OD/2, BAND_Z0],
                [CROWN_OD/2, CROWN_Z1], [TUBE_ID/2 + 0.5, CROWN_Z1], [TUBE_ID/2 + 0.5, CROWN_Z0], [SKIRT_RI, CROWN_Z0]]);
            translate([0, 0, TUBE_Z0]) cylinder(d=TUBE_OD, h=CROWN_Z0 - TUBE_Z0 + 0.5);            // inner tube (overlaps web)
            rotate(90) rotate([90, 0, 0]) linear_extrude(3, center=true)                           // key rib, 45-deg end
                polygon([[TUBE_OD/2 - 0.5, TUBE_Z0 + 2], [TUBE_OD/2 + 1.1, TUBE_Z0 + 2], [TUBE_OD/2 + 1.1, TUBE_Z0 + 14 - 1.6], [TUBE_OD/2 - 0.5, TUBE_Z0 + 14]]);
            for (a = CATCH_ANG) rotate(a) rotate([90, 0, 0]) linear_extrude(INS_H + 4, center=true)   // catch-screw ribs
                polygon([[POCKET_D/2 - 0.2, FIL_Z0 + 1], [RIB_RO, FIL_Z0 + 1], [RIB_RO, BAND_Z0 + 0.3 - (RIB_RO - CROWN_OD/2 + 0.2)],
                         [CROWN_OD/2 - 0.2, BAND_Z0 + 0.3], [POCKET_D/2 - 0.2, BAND_Z0 + 0.3]]);
        }
        translate([0, 0, TUBE_Z0 - 1]) cylinder(d=TUBE_ID, h=CROWN_Z0 - TUBE_Z0 + 1.01);         // tube bore
        // O-ring V grooves on the tube OD, 90 deg, cut straight through the key rib. A ring touching both flanks is
        // squeezed OR_SQ of its section against the stator bore (r TUBE_OD/2 + 0.2).
        for (zc = TG_Z) let(rc = TUBE_OD/2 + 0.2 + OR_SQ*OR_CS - OR_CS/2, ra = rc - OR_CS/2*sqrt(2), ro = TUBE_OD/2 + 3)
            rotate_extrude() polygon([[ra, zc], [ro, zc - (ro - ra)], [ro, zc + (ro - ra)]]);
        translate([0, 0, CROWN_Z0 - 0.01]) cylinder(r1=TUBE_ID/2, r2=POCKET_D/2, h=TAIL_Z0 - 0.5 - CROWN_Z0 + 0.02);  // 45-deg cone
        translate([0, 0, TAIL_Z0 - 0.5]) cylinder(d=POCKET_D, h=CROWN_Z1 - TAIL_Z0 + 2);          // pocket
        translate([0, 0, RING_BAND_Z - 1.0]) cylinder(r1=POCKET_D/2, r2=RING_BIG_D/2 + 0.2, h=RING_BIG_D/2 + 0.2 - POCKET_D/2);
        translate([0, 0, RING_BAND_Z - 1.0 + RING_BIG_D/2 + 0.2 - POCKET_D/2 - 0.01]) cylinder(d=RING_BIG_D + 0.4, h=20);
        for (a = SLOT_ANG) rotate(a) translate([18, -SLOT_W/2, SEAT_Z - 10.6]) cube([15, SLOT_W, 20]);   // thumbscrew slots
        // v2.3c low-friction swivel: both flange faces relieved 0.3 mm except 6 rounded pads each (top pads bear on the
        // snap ring, bottom pads on the pocket floor; staggered 30 deg). Defined contacts + grease pockets.
        union() {
            difference() {      // top face (snap-ring side)
                translate([0, 0, FLANGE_Z0 + FLANGE_T - 0.3]) difference() {
                    cylinder(r=FLANGE_RO + 0.1, h=0.31, $fn=180); cylinder(r=SKIRT_RO + FLANGE_CH - 0.05, h=1, $fn=180); }
                for (a = [0:60:359]) rotate(a) translate([32.0, 0, FLANGE_Z0]) cylinder(d=4, h=FLANGE_T + 1, $fn=32);
            }
            difference() {      // bottom face (pocket-floor side)
                translate([0, 0, FLANGE_Z0 - 0.01]) difference() {
                    cylinder(r=FLANGE_RO + 0.1, h=0.31, $fn=180); cylinder(r=SKIRT_RI - 0.1, h=1, $fn=180); }
                for (a = [30:60:389]) rotate(a) translate([31.0, 0, FLANGE_Z0 - 1]) cylinder(d=4, h=FLANGE_T + 1, $fn=32);
            }
        }
        if (SPR_N > 0) for (i = [0:SPR_N-1]) rotate(SPR_ANG0 + i*360/SPR_N) translate([SPR_R, 0, CROWN_Z0 - 0.01])
            cylinder(d=SPR_PD, h=SPR_DEPTH + 0.01, $fn=32);                                      // preload spring pockets
        for (a = CATCH_ANG) rotate(a) translate([RIB_RO + 0.01, 0, CATCH_Z]) rotate([0, -90, 0]) {
            insert_hole(4, 0); cylinder(d=4.4, h=12, $fn=24);
        }
    }
}

// v2.2 swivel retainer (glued to the nut top). Print TOP FACE DOWN: the lip is then on top and needs no support.
// v21 = true: flat ring for the PRINTED v2.1 drawtube (flat flange, skirt OD 63.2): 0.55 mm over the flange, ~0.3 axial play.
RET_V21_RI = 31.6 + 0.25;
module swivel_retainer(t=0, v21=false) {
    if (v21) translate([0, 0, t]) difference() {
        translate([0, 0, NUT_Z0 + NUT_H]) cylinder(r=RET_RO, h=RET_H);
        translate([0, 0, NUT_Z0 + NUT_H - 1]) cylinder(r=RET_V21_RI, h=RET_H + 2);
    } else {
    FZ1 = FLANGE_Z0 + FLANGE_T; ZN = NUT_Z0 + NUT_H;
    off = RET_G*sqrt(2);                                     // horizontal offset of a 45-deg cone for normal gap RET_G
    z_ri = FZ1 + off - (RET_RI - SKIRT_RO);                 // where the lip cone meets RET_RI
    z_lo = FZ1 + off - (RET_LIP_R - SKIRT_RO);              // where it meets RET_LIP_R
    translate([0, 0, t]) rotate_extrude()
        polygon([[RET_RI, ZN + RET_H], [RET_RO, ZN + RET_H], [RET_RO, ZN], [RET_LIP_R, ZN], [RET_LIP_R, z_lo], [RET_RI, z_ri]]);
    }
}

// v2.3 snap ring. Squeeze the lugs, slide it over the crown, push into the pocket; it springs into the groove.
// v2.3f (11/11, the author: ring "wants to pop out" under load/friction): bigger pull tabs + a separate LOCK KEY that drops
// into the ring gap between the tabs after the ring is seated. With the key in, the gap cannot close, so the ring
// cannot contract out of its 0.9 mm-deep groove; pull the key to remove the ring as before.
//   Tabs: 5 mm wide (was 4), stem 0.9 radial (was 0.75), head 1.45 radial (seated r 31.75..33.2) standing 4.5 mm
//   above the nut top (was 2.5). Head outer r 33.2 seated: 0.45 inside the motor-arm stop tab (r 33.65) and 1.8
//   inside the pinion tips (r 35); the stem below the nut top still passes the r 32.7 mouth.
LUG_W = 5.0; LUG_T = 0.9; LUG_HEAD_T = 1.45;
LUG_UP = 4.5;                                    // tab height above the nut top
LUG_HEAD_Z = 0.5;                                // head starts this far above the nut top (ring float 0.35 + margin)
function cr_dr(seated) = seated ? CR_RO - GR_R : 0;
function cr_ga(seated) = (CR_GAP - (seated ? 2*PI*cr_dr(seated) : 0))/(CR_RO - cr_dr(seated))*180/PI;   // gap angle
module snap_ring_body(t=0, seated=true) {        // seated: drawn compressed to the groove root (assembly views)
    dr = cr_dr(seated);
    ro = CR_RO - dr; ri = CR_RI - dr;
    ga = cr_ga(seated);
    la = LUG_W/ri*180/PI;
    ZT = CR_T + GR_LAND;                         // nut top, relative to the ring bottom
    translate([0, 0, CR_Z0 + t]) {
        rotate_extrude(angle=360 - ga, $fn=180) translate([ri, 0]) square([ro - ri, CR_T]);
        for (a0 = [0, 360 - ga - la]) rotate(a0) rotate_extrude(angle=la, $fn=180)
            polygon([[ri, 0], [ri + LUG_T, 0], [ri + LUG_T, ZT + LUG_HEAD_Z],
                      [ri + LUG_HEAD_T, ZT + LUG_HEAD_Z + (LUG_HEAD_T - LUG_T)],      // 45-deg underside: prints flat
                      [ri + LUG_HEAD_T, ZT + LUG_UP], [ri, ZT + LUG_UP]]);
    }
}
module snap_ring(t=0, seated=true) { difference() { snap_ring_body(t, seated); translate([0, 0, CR_Z0 + t]) tab_notches(seated); } }
// Lock key (v2.3f friction fit -> v2.3g SNAP): tongue between the ring ends (below the nut top) + body between the
// tab heads + bar resting on both tabs. v2.3g adds a flexible leg just outside each tab head with a hook that clicks into
// a notch in the tab's outer side face near the bottom of the head, so the key snaps in and stays. Removal: firm pull on
// the bar (45-deg back face on the hook) or spread the two legs with a fingernail. The legs are 0.4 off the tabs and
// slotted up into the bar (to 0.6 below its top) so they flex over ~4.5 mm (~1.4% strain at 0.25 catch in PETG).
// hd = catch depth (hook overlap into the notch): print h20/h25/h30 and keep the one that clicks firmly.
KEY_RI = SKIRT_RO + 0.4;                         // 31.0: 0.4 off the (non-rotating) drawtube skirt
KEY_RO_T = NUT_POCKET_R - 0.15;                  // tongue passes the pocket mouth
KEY_BAR_T = 2.8; KEY_EAR = 1.2;   // v2.4: bar 1.8 -> 2.8 (the author: snap legs' top bar too fragile)
KEY_BAR_WEB = 1.6;                               // bar left above the flex slots (was 0.6)
KEY_LEG_G = 0.4; KEY_LEG_T = 0.8;                // leg gap to the tab / leg thickness (tangential)
NOTCH_D = 0.35; NOTCH_Z = [0.5, 1.95];           // notch in the tab side face, above the nut top
HOOK_Z0 = 0.6; HOOK_RAMP = 0.5; HOOK_TOP = 1.6;  // leg tip / lead-in ramp height / start of the 45-deg back face
function key_rm() = (KEY_RI + CR_RI - cr_dr(true) + LUG_HEAD_T)/2;
module tab_notches(seated) {                     // subtracted from the ring (tab outer sides)
    dr = cr_dr(seated); ri = CR_RI - dr; ga = cr_ga(seated); la = LUG_W/ri*180/PI;
    rm = key_rm() + (seated ? 0 : CR_RO - GR_R); nd = NOTCH_D/rm*180/PI;
    ZT = CR_T + GR_LAND;
    e = 0.3/rm*180/PI;                           // run the cut past the tab face (no coplanar faces)
    for (a = [la - nd, 360 - ga - la - e]) rotate(a) rotate_extrude(angle=nd + e, $fn=360)
        translate([ri - 0.2, ZT + NOTCH_Z[0]]) square([LUG_HEAD_T + 0.4, NOTCH_Z[1] - NOTCH_Z[0]]);
}
module snap_lock(t=0, c=0.05, hd=0.25) {
    ri0 = CR_RI - cr_dr(true);                   // seated ring/tab inner radius
    rh = ri0 + LUG_HEAD_T;                       // seated tab-head outer radius (33.2)
    ga = cr_ga(true); la = LUG_W/ri0*180/PI;
    ZT = CR_T + GR_LAND; ZB = ZT + LUG_UP;       // nut top / bar bottom (ring-bottom coords)
    rm = key_rm(); deg = 180/PI/rm;              // mm (tangential) -> degrees at the key's mid radius
    a0 = 360 - ga + c*deg; aw = ga - 2*c*deg;    // key sector between the ring ends
    g = KEY_LEG_G*deg; lt = KEY_LEG_T*deg; ea = KEY_EAR*deg;
    p1 = la + g;                                 // tab-1 leg inner face (tab 1 spans 0..la)
    p2 = 360 - ga - la - g;                      // tab-2 leg inner face (tab 2 ends at 360-ga-la)
    hp = KEY_LEG_G + hd;                         // hook protrusion from the leg face
    hook2d = [[0, ZT + HOOK_Z0], [hp, ZT + HOOK_Z0 + HOOK_RAMP], [hp, ZT + HOOK_TOP], [0, ZT + HOOK_TOP + hp]];
    translate([0, 0, CR_Z0 + t]) difference() {
        union() {
            rotate(a0) rotate_extrude(angle=aw, $fn=360)     // tongue + body, 0.5 lead-in chamfers at the tip
                polygon([[KEY_RI + 0.5, 0.2], [KEY_RO_T - 0.5, 0.2], [KEY_RO_T, 0.7], [KEY_RO_T, ZT + LUG_HEAD_Z],
                         [rh, ZT + LUG_HEAD_Z + (rh - KEY_RO_T)], [rh, ZB + 0.01], [KEY_RI, ZB + 0.01], [KEY_RI, 0.7]]);
            // bar: from beyond leg 2 (angle p2-lt-ea, i.e. just below 360) round through the gap to beyond leg 1
            rotate(p2 - lt - ea - 360) rotate_extrude(angle=(p1 + lt + ea) - (p2 - lt - ea - 360), $fn=360)
                translate([KEY_RI, ZB]) square([rh - KEY_RI, KEY_BAR_T]);
            for (L = [[p1, 0], [p2 - lt, 1]]) rotate(L[0]) rotate_extrude(angle=lt, $fn=360)   // legs
                translate([KEY_RI, ZT + HOOK_Z0]) square([rh - KEY_RI, ZB - ZT - HOOK_Z0 + 0.01]);
            rotate(p1) rotate([90, 0, 90]) translate([0, 0, KEY_RI]) linear_extrude(rh - KEY_RI)   // hook 1 (toward -tangent)
                polygon([for (q = hook2d) [-q[0], q[1]]]);
            rotate(p2) rotate([90, 0, 90]) translate([0, 0, KEY_RI]) linear_extrude(rh - KEY_RI)   // hook 2 (toward +tangent)
                polygon(hook2d);
        }
        // flex slots: leg gap continued up into the bar, leaving KEY_BAR_WEB of bar on top
        for (a = [la, p2]) rotate(a) rotate_extrude(angle=g, $fn=360)
            translate([KEY_RI - 1, ZB - 0.01]) square([rh - KEY_RI + 2, KEY_BAR_T - KEY_BAR_WEB + 0.01]);
    }
}

module ring_profile2d(inner_d1, inner_d2) {   // camera end up; bottom at 0
    polygon([[inner_d2/2, 0], [RING_TAIL_D/2, 0], [RING_TAIL_D/2, RING_TAIL_H], [RING_GROOVE_D/2, RING_TAIL_H],
             [RING_GROOVE_D/2, RING_TAIL_H + RING_GROOVE_W - 1.2], [RING_BIG_D/2, RING_TAIL_H + RING_GROOVE_W + 1.2],
             [RING_BIG_D/2, RING_H], [inner_d1/2, RING_H], [inner_d1/2, RING_H - 9], [inner_d2/2, RING_H - 9]]);
}
module camera_ring(t=0) { translate([0, 0, TAIL_Z0 + t]) rotate_extrude() ring_profile2d(RING_M42_MINOR, RING_TAIL_BORE); }

// eyepiece insert: ring outside profile (tail top chamfered 45 deg so it prints flange-down and the catch screws
// push it down), flange on the crown rim, brass band + 3 thumbscrews reached through the rim slots.
module insert_profile2d() {
    polygon([[BARREL_BORE/2, 0], [RING_TAIL_D/2, 0], [RING_TAIL_D/2, RING_TAIL_H - (RING_TAIL_D - RING_GROOVE_D)/2],
             [RING_GROOVE_D/2, RING_TAIL_H], [RING_GROOVE_D/2, RING_TAIL_H + RING_GROOVE_W - 1.2],
             [RING_BIG_D/2, RING_TAIL_H + RING_GROOVE_W + 1.2], [RING_BIG_D/2, RING_H], [CROWN_OD/2, RING_H],
             [CROWN_OD/2, RING_H + INS_FL_T], [BARREL_BORE/2, RING_H + INS_FL_T]]);
}
module eyepiece_insert(t=0) {
    translate([0, 0, TAIL_Z0 + t]) difference() {
        rotate_extrude() insert_profile2d();
        translate([0, 0, RING_H - 4.62 - BAND_H/2 - 0.15]) cylinder(d=BAND_GD, h=BAND_H + 0.3);
        for (a = SLOT_ANG) rotate(a) translate([RING_BIG_D/2 + 0.01, 0, RING_H - 4.62]) rotate([0, -90, 0]) {
            insert_hole(4, 0); cylinder(d=4.4, h=8, $fn=24);
        }
    }
}

module pinion() {
    rotate(MOTOR_ANG) translate([CD, 0, NUT_Z0 - 1.5]) difference() {
        union() {
            linear_extrude(NUT_H + TRAVEL + 3) gear2d(GEAR_M, PIN_Z);
            translate([0, 0, NUT_H + TRAVEL + 3 - 0.01]) cylinder(d=4, h=3.5);      // top journal
        }
        translate([0, 0, -0.01]) intersection() { cylinder(d=5.15, h=9.5, $fn=32); cube([3.1, 10, 20], center=true); }
    }
}

// Motor frame v2.1: BASE (collar + ears + motor plate, all flush at PLATE_Z1 -> prints upside down, no supports)
// + ARM (post + pinion journal arm, prints arm-down) joined by one M4 screw from under the plate into an insert.
PLATE_Z1 = CUP_TH_Z0 - 0.5; PLATE_Z0 = PLATE_Z1 - 3;          // = collar top / motor face
TOP_Z0 = NUT_Z0 + NUT_H + TRAVEL + 1.6; TOP_Z1 = TOP_Z0 + 3;
EAR_W = 16; EAR_Y1 = CUP_TH_MAJ/2 + 11; EAR_Z1 = PLATE_Z1;
EAR_SY = CUP_TH_MAJ/2 + 6.5; EAR_SZ = (-CUP_L + EAR_Z1)/2;
POST_X0 = CD + 12; POST_W = 9; POST_Y0 = -26; POST_L = 12;     // post footprint (frame rotated by MOTOR_ANG)
POST_C = [POST_X0 + POST_W/2, POST_Y0 + POST_L/2];
// v2.6 (2026-11-13): the v2.1 base had no way to fix the motor (plate r 17 stopped short of the 28BYJ ear holes at
// +-17.5) and a bolt + loose nut across the clamp ears. Now:
//  - ears 3 mm deeper (EAR_DROP, the author: room below the collar at noon) -> bolt axis 1.5 lower, 2.45 mm wall around an
//    M4 heat-set pocket (5.6 x 6.0) pressed in from the +X ear face; plain M4 clearance through the -X ear.
//  - plate grows over both ear holes: 2x M3 clearance (3.4) at the 28BYJ ear centres; M3 screws go DOWN through plate +
//    motor ear into M3 heat-set inserts in the motor cover bosses (one pair of screws holds motor + cover).
FRAME26 = true;
EAR_DROP = FRAME26 ? 3 : 0;
BYJ_PITCH = P_hardware_byj_ear_pitch; BYJ_OFF = P_hardware_byj_shaft_offset;
BYJ_EAR_T = need(P_hardware_byj_ear_t, 1.0, "hardware.byj_ear_t");     // STAND-IN 1.0: caliper the ear thickness
MC = CD + BYJ_OFF;                                                       // motor body centre (frame coords, before MOTOR_ANG)
EAR_SZ26 = (-CUP_L - EAR_DROP + EAR_Z1)/2;
module motor_frame_base() {
    zc0 = -CUP_L;
    ez0 = zc0 - EAR_DROP;
    difference() {
        union() {
            translate([0, 0, zc0]) cylinder(r=CUP_TH_MAJ/2 - CUP_TH_D + 4, h=PLATE_Z1 - zc0);
            translate([-EAR_W/2, CUP_TH_MAJ/2 - 3, ez0]) cube([EAR_W, EAR_Y1 - (CUP_TH_MAJ/2 - 3), EAR_Z1 - ez0]);  // clamp ears
            rotate(MOTOR_ANG) hull() {
                translate([CUP_TH_MAJ/2 - 1, -12, PLATE_Z0]) cube([1, 24, PLATE_Z1 - PLATE_Z0]);
                translate([MC, 0, PLATE_Z0]) cylinder(r=17, h=PLATE_Z1 - PLATE_Z0);
                if (FRAME26) for (s = [-1, 1]) translate([MC, s*BYJ_PITCH/2, PLATE_Z0]) cylinder(r=5, h=PLATE_Z1 - PLATE_Z0, $fn=40);
                translate([POST_X0 - 1, POST_Y0 - 1, PLATE_Z0]) cube([POST_W + 2, POST_L + 2, PLATE_Z1 - PLATE_Z0]);
            }
        }
        translate([0, 0, zc0 - EAR_DROP - 1]) cylinder(r=CUP_TH_MAJ/2 - CUP_TH_D + 0.15, h=PLATE_Z1 - zc0 + EAR_DROP + 2);
        translate([-0.75, CUP_TH_MAJ/2 - 3, ez0 - 1]) cube([1.5, EAR_Y1, EAR_Z1 - ez0 + 2]);       // clamp split
        if (FRAME26) {
            translate([-EAR_W, EAR_SY, EAR_SZ26]) rotate([0, 90, 0]) cylinder(d=P_hardware_m4_clear, h=2*EAR_W, $fn=24);  // M4 screw
            translate([EAR_W/2 + 0.01, EAR_SY, EAR_SZ26]) rotate([0, -90, 0]) insert_hole(4, 0);   // M4 heat-set, from the +X face
        } else
            translate([-EAR_W, EAR_SY, EAR_SZ]) rotate([0, 90, 0]) cylinder(d=P_hardware_m4_clear, h=2*EAR_W, $fn=24);  // M4 bolt + nut
        rotate(MOTOR_ANG) {
            if (FRAME26) for (s = [-1, 1]) translate([MC, s*BYJ_PITCH/2, PLATE_Z0 - 1]) cylinder(d=3.4, h=5, $fn=24);  // M3 motor screws
            translate([CD, 0, PLATE_Z0 - 1]) cylinder(d=9.6, h=5);                                     // motor boss / knob journal
            translate([POST_C[0], POST_C[1], PLATE_Z0 - 1]) cylinder(d=P_hardware_m4_clear, h=5, $fn=24);  // arm screw
            translate([POST_X0 - 0.15, POST_Y0 - 0.15, PLATE_Z1 - 0.6]) cube([POST_W + 0.3, POST_L + 0.3, 1]);  // post locator
        }
    }
}
module motor_frame_arm() {
    rotate(MOTOR_ANG) difference() {
        union() {
            translate([POST_X0, POST_Y0, PLATE_Z1 - 0.5]) cube([POST_W, POST_L, TOP_Z1 - PLATE_Z1 + 0.5]);   // post (0.5 in locator)
            hull() {
                translate([POST_X0, POST_Y0, TOP_Z0]) cube([POST_W, POST_L, TOP_Z1 - TOP_Z0]);
                translate([CD, 0, TOP_Z0]) cylinder(r=5, h=TOP_Z1 - TOP_Z0);
            }
            // v2.3c overtravel stop: with the narrowed lip the nut could run off the top of the thread. This tab sits
            // 1.6 mm above the nut at t = TRAVEL, over the tooth ring (r 34.75-37), away from the pinion.
            hull() {
                translate([CD, 0, TOP_Z0]) cylinder(r=5, h=TOP_Z1 - TOP_Z0);
                translate([STOP_P[0], STOP_P[1], TOP_Z0]) cylinder(r=2, h=TOP_Z1 - TOP_Z0, $fn=24);
            }
        }
        translate([CD, 0, TOP_Z0 - 1]) cylinder(d=4.3, h=5);                                            // pinion journal
        translate([POST_C[0], POST_C[1], PLATE_Z1 - 0.5 - 0.01]) insert_hole(4, 0.5);                 // M4 insert, from below
    }
}
module motor_frame() { motor_frame_base(); motor_frame_arm(); }

// Hand knob: stands in for the 28BYJ. Its D-shaft enters the pinion bore from below through the motor-boss
// hole (same assembly order as the motor), journal rides in that hole, knob hangs under the plate.
// 72:12 = 6:1 -> 1/3 mm of focus per knob turn, ~0.93 um per degree.
KNOB_D = 32; KNOB_H = 10; KNOB_Z1 = -CUP_L - 0.8;      // knob top below the frame collar (collar r 32.2, knob reaches r 26)
module hand_knob() {
    plate_z0 = PLATE_Z0; plate_z1 = PLATE_Z1;            // = motor_frame plate
    rotate(MOTOR_ANG) translate([CD, 0, 0]) {
        translate([0, 0, KNOB_Z1 - KNOB_H]) difference() {                // knob (below the collar), flutes for gloves
            cylinder(d=KNOB_D, h=KNOB_H, $fn=96);
            for (a = [0:360/18:359]) rotate(a) translate([KNOB_D/2 + 0.6, 0, -1]) cylinder(d=3.2, h=KNOB_H + 2, $fn=16);
        }
        translate([0, 0, KNOB_Z1 - 0.01]) cylinder(d=9.25, h=plate_z1 + 0.3 - KNOB_Z1 + 0.01, $fn=48);  // stem + journal in the 9.6 hole
        translate([0, 0, plate_z1 + 0.3 - 0.01]) intersection() {                   // D-shaft into the pinion (5.15 / 3.1 bore)
            cylinder(d=5.1, h=8.6, $fn=32); cube([3.0, 10, 20], center=true);
        }
    }
}

module motor_dummy() {   // 28BYJ-48 hanging below the plate, shaft up (Elegoo kit datasheet: 28 x 19 body, ears R3.5 at
                         // 35 pitch, shaft offset 8, wire cap 14.5 wide reaching 17.5 from the body centre, opposite the shaft)
    H = P_hardware_byj_body_h;
    rotate(MOTOR_ANG) translate([MC, 0, PLATE_Z0]) {
        translate([0, 0, -H]) cylinder(d=P_hardware_byj_body_d, h=H, $fn=64);
        translate([0, -P_hardware_byj_cap_w/2, -H]) cube([P_hardware_byj_cap_reach, P_hardware_byj_cap_w, H]);   // wire cap (full height, conservative)
        translate([0, 0, -BYJ_EAR_T]) difference() {
            hull() for (s=[-1,1]) translate([0, s*BYJ_PITCH/2, 0]) cylinder(r=P_hardware_byj_ear_r, h=BYJ_EAR_T, $fn=32);
            for (s=[-1,1]) translate([0, s*BYJ_PITCH/2, -1]) cylinder(d=P_hardware_byj_ear_hole, h=BYJ_EAR_T + 2, $fn=24);
        }
        translate([-BYJ_OFF, 0, 0]) { cylinder(d=P_hardware_byj_boss_d, h=P_hardware_byj_boss_h, $fn=40);
            intersection() { cylinder(d=P_hardware_byj_shaft_d, h=P_hardware_byj_shaft_len, $fn=32);
                             cube([P_hardware_byj_shaft_flat, 10, 30], center=true); } }
    }
}

// v2.6 motor cover (plain PETG): cup around the 28BYJ body + wire cap, two bosses under the motor ears carrying M3
// heat-set inserts (3.7 x 5.8, from the top). 2x M3x10 down through plate + ear into the inserts clamp the motor ears
// between plate and bosses. Cable leaves through a slot in the cap-end wall (open at the rim, so the cover slides up
// over the already-wired motor) and is zip-tied to the tab under it. Rim stays 0.3 below the boss tops (boss decides).
MCV_CLR = 0.5; MCV_W = 1.6; MCV_FLOOR = 1.6; MCV_BOT_CLR = 1.0; MCV_BOSS_D = 8;
MCV_Z1 = PLATE_Z0 - BYJ_EAR_T;                                            // boss tops = motor ear undersides
MCV_Z0 = PLATE_Z0 - P_hardware_byj_body_h - MCV_BOT_CLR - MCV_FLOOR;      // cover bottom
MCV_SLOT_W = 7; MCV_TAB_L = 9;
module mcv_cavity2d(o=0) {
    circle(r=P_hardware_byj_body_d/2 + MCV_CLR + o, $fn=96);
    translate([0, -(P_hardware_byj_cap_w/2 + MCV_CLR + o)]) square([P_hardware_byj_cap_reach + MCV_CLR + o, P_hardware_byj_cap_w + 2*(MCV_CLR + o)]);
}
module motor_cover() {
    rotate(MOTOR_ANG) translate([MC, 0, 0]) {
        reach = P_hardware_byj_cap_reach + MCV_CLR + MCV_W;
        difference() {
            union() {
                translate([0, 0, MCV_Z0]) linear_extrude(MCV_Z1 - 0.3 - MCV_Z0) mcv_cavity2d(MCV_W);
                for (s=[-1,1]) translate([0, s*BYJ_PITCH/2, MCV_Z0]) cylinder(d=MCV_BOSS_D, h=MCV_Z1 - MCV_Z0, $fn=48);
                translate([reach - 0.01, -6, MCV_Z0]) cube([MCV_TAB_L, 12, MCV_FLOOR]);                    // cable-tie tab
            }
            translate([0, 0, MCV_Z0 + MCV_FLOOR]) linear_extrude(50) mcv_cavity2d(0);                    // motor cavity
            for (s=[-1,1]) translate([0, s*BYJ_PITCH/2, MCV_Z1]) mirror([0, 0, 1]) {
                insert_hole3();                                                                         // M3 heat-set
                translate([0, 0, LK_INS_L - 0.01]) cylinder(d=2.8, h=4, $fn=24);                        // screw-tip relief
            }
            translate([reach - MCV_W - 1, -MCV_SLOT_W/2, MCV_Z0 + MCV_FLOOR]) cube([MCV_W + 2, MCV_SLOT_W, 50]);   // cable slot
            translate([reach + MCV_TAB_L/2 - 1, -4.5, MCV_Z0 - 1]) cube([2.2, 3.2, MCV_FLOOR + 2]);       // tie slots
            translate([reach + MCV_TAB_L/2 - 1,  1.3, MCV_Z0 - 1]) cube([2.2, 3.2, MCV_FLOOR + 2]);
        }
    }
}
module insert_hole3() {   // the author's M3 heat-set: 3.7 x 5.8 + 0.8 lead-in (as the v2.5c drawtube bosses)
    translate([0, 0, -0.01]) cylinder(d=LK_INS_D, h=LK_INS_L, $fn=40);
    translate([0, 0, -0.01]) cylinder(d1=LK_INS_D + 0.8, d2=LK_INS_D, h=0.6, $fn=40);
}
module m3_screws() { rotate(MOTOR_ANG) for (s=[-1,1]) translate([MC, s*BYJ_PITCH/2, PLATE_Z1]) {
    cylinder(d=5.5, h=3, $fn=24); translate([0, 0, -10]) cylinder(d=3, h=10, $fn=16); } }   // M3x10 SHCS envelope

// =====================================================================================================================
// v2.5 (2026-11-11): M42F -> M48M adapter THREADED INTO THE CROWN (replaces the v2.4 set-screw design, never printed).
// Adapter (the author, calipered): 5.0 tall, M48x0.75 outside + M42x0.75 inside full height, OD 47.98, faces flat/square.
//  - Crown carries a printed internal M48x0.75 thread (the author prints fine pitches OK). The adapter screws in until its top
//    is 0.5..1.25 mm PROUD of the crown rim (any rotation -> any camera angle; a turn = 0.75 mm, absorbed by focus travel)
//    and two M3 set screws (0/180, flat or nylon tip) lock it.
//  - The 705C screws into the adapter; its face seats on the adapter's machined top face (metal datum, square).
//  - Eyepiece insert: male M42x0.75 into the adapter + a 7 mm collar above it with the brass band + 3 M4 thumbscrews
//    (the grip has to sit above the adapter to be reachable). Eyepiece shoulder = camera face + 7 -> shared strut stop
//    re-centred: t_cam ~5.5, t_vis ~2.0 (both inside 0..8).
V25 = true;
AD_OD = 47.98; AD_H = 5.0; AD_NOTCH = 2.0;
M48_CLR = 0.40;                                  // v2.5c: 0.20 -> 0.40. The author's PETG drawtube printed the thread crests at ~47.18
                                                 // (drawn 47.58, 0.4 under) and the adapter wouldn't thread fully in.
M42_CLR = -0.10;                                 // v2.5b: drawn major 42.2. The author's first insert (drawn 41.7) printed 41.2 vs the
                                                 // adapter's 41.3 minor -> barely caught, pulled out. +0.5 drawn -> ~41.7 printed.
function m48_tool(c) = v60(48.0 + 2*c, 0.75, 0.41);          // cut from the crown -> internal thread, root r 24+c
function m42_male(c) = v60(42.0 - 2*c, 0.75, 0.41);          // insert's male thread
CROWN25_OD = 53;
TH25_L = 5.5; RELIEF25 = 0.5;
CONE25_TOP = CROWN_Z0 + (24.0 + M48_CLR - TUBE_ID/2);       // 45-deg cone from the tube bore up to the thread root
RIM25 = CONE25_TOP + RELIEF25 + TH25_L;                      // crown rim at t = 0 (17.7)
AD_PROUD = 0.875;                                            // nominal adapter top above the rim (0.5..1.25)
SEAT25 = RIM25 + AD_PROUD;                                   // camera face at t = 0
EP25_X = 10.0;                                               // eyepiece shoulder above the camera face (v2.5d: 7 -> 10, the author 11-15)
LK_A = 3.0; LK_ANG = [0, 180];                               // lock set screws: axis below the rim
// v2.5b (the author): M3 heat-set inserts in the bosses. His inserts: 3.48 smooth body, 4.10 over the knurls -> hole 3.7
// (0.2 under the knurl radius each side), 5.8 deep (takes 4 or 5.7 mm lengths), 0.8 lead-in chamfer, M3 clearance 3.2
// through to the thread. 1.0 mm wall between the insert pocket and the thread root.
LK_INS_D = 3.7; LK_INS_L = 5.8; LK_CLR = 3.2;
LK_RIB_RO = 24.0 + M48_CLR + 1.0 + LK_INS_L; LK_RIB_W = 7.5; LK_RIB_H = LK_A + 3.0;
echo(str("LAYOUT v2.5: rim ", RIM25, ", camera face ", SEAT25, " (v2.3 ", SEAT_Z, ", drop ", SEAT_Z - SEAT25, "), eyepiece shoulder ", SEAT25 + EP25_X));

module m48_female_cut(c, h) { thread_male(m48_tool(c), 0.75, h, 180); }

// v2.7b (2026-11-18, the author): third O-ring near the tube's bottom end for the longer travel. In the stator bore (z -20..3)
// for t >= ~4.5; with the -17.5 ring it gives 7 mm of guide spacing up to t 15 (the -7.5 ring leaves the bore at t ~9.5).
// Below t ~4.5 it hangs free under the plug (boss thread minor r ~21 > ring OD r 19.4). Same V gland, 1.7 mm of tube below.
TG25_Z = concat([TUBE_Z0 + 3.5], TG_Z);
echo(str("v2.7b drawtube O-rings z ", TG25_Z, ": in the bore (-20..2) for t ", -20 - TG25_Z[0], "..", 2 - TG25_Z[0], " / ",
         -20 - TG25_Z[1], "..", 2 - TG25_Z[1], " / ", -20 - TG25_Z[2], "..", 2 - TG25_Z[2]));
module drawtube25(t=0) {
    FZ1 = FLANGE_Z0 + FLANGE_T;
    FIL_Z0 = CROWN_Z0 + 2.5; CR = CROWN25_OD/2; FIL_Z1 = FIL_Z0 + SKIRT_RO - CR;
    translate([0, 0, t]) difference() {
        union() {
            rotate_extrude() polygon([
                [SKIRT_RI, FLANGE_Z0], [FLANGE_RO, FLANGE_Z0], [FLANGE_RO, FZ1], [SKIRT_RO + FLANGE_CH, FZ1],
                [SKIRT_RO, FZ1 + FLANGE_CH], [SKIRT_RO, FIL_Z0], [CR, FIL_Z1], [CR, RIM25],
                [TUBE_ID/2 + 0.5, RIM25], [TUBE_ID/2 + 0.5, CROWN_Z0], [SKIRT_RI, CROWN_Z0]]);
            translate([0, 0, TUBE_Z0]) cylinder(d=TUBE_OD, h=CROWN_Z0 - TUBE_Z0 + 0.5);
            rotate(90) rotate([90, 0, 0]) linear_extrude(3, center=true)
                polygon([[TUBE_OD/2 - 0.5, TUBE_Z0 + 2], [TUBE_OD/2 + 1.1, TUBE_Z0 + 2], [TUBE_OD/2 + 1.1, TUBE_Z0 + 14 - 1.6], [TUBE_OD/2 - 0.5, TUBE_Z0 + 14]]);
            for (a = LK_ANG) rotate(a) translate([0, -LK_RIB_W/2, RIM25 - LK_RIB_H]) cube([LK_RIB_RO, LK_RIB_W, LK_RIB_H]);
        }
        translate([0, 0, TUBE_Z0 - 1]) cylinder(d=TUBE_ID, h=CROWN_Z0 - TUBE_Z0 + 1.01);
        for (zc = TG25_Z) let(rc = TUBE_OD/2 + 0.2 + OR_SQ*OR_CS - OR_CS/2, ra = rc - OR_CS/2*sqrt(2), ro = TUBE_OD/2 + 3)
            rotate_extrude() polygon([[ra, zc], [ro, zc - (ro - ra)], [ro, zc + (ro - ra)]]);   // v2.3 V gland (proven in print)
        translate([0, 0, CROWN_Z0 - 0.01]) cylinder(r1=TUBE_ID/2, r2=24.0 + M48_CLR, h=CONE25_TOP - CROWN_Z0 + 0.02);
        translate([0, 0, CONE25_TOP]) cylinder(r=24.0 + M48_CLR, h=RELIEF25 + 0.01, $fn=180);                 // thread relief
        translate([0, 0, CONE25_TOP + RELIEF25]) m48_female_cut(M48_CLR, TH25_L + 1);                        // M48x0.75
        translate([0, 0, RIM25 - 0.6]) cylinder(r1=23.6 + M48_CLR, r2=24.4 + M48_CLR, h=0.61, $fn=180);      // entry chamfer
        for (a = LK_ANG) rotate(a) translate([0, 0, RIM25 - LK_A]) rotate([0, 90, 0]) {                  // M3 heat-set insert bosses
            translate([0, 0, 23]) cylinder(d=LK_CLR, h=LK_RIB_RO, $fn=24);
            translate([0, 0, LK_RIB_RO - LK_INS_L]) cylinder(d=LK_INS_D, h=LK_INS_L + 1, $fn=40);
            translate([0, 0, LK_RIB_RO - 0.6]) cylinder(d1=LK_INS_D, d2=LK_INS_D + 0.8, h=0.61, $fn=40);
        }
        union() {   // v2.3c flange pads (unchanged)
            difference() {
                translate([0, 0, FLANGE_Z0 + FLANGE_T - 0.3]) difference() {
                    cylinder(r=FLANGE_RO + 0.1, h=0.31, $fn=180); cylinder(r=SKIRT_RO + FLANGE_CH - 0.05, h=1, $fn=180); }
                for (a = [0:60:359]) rotate(a) translate([32.0, 0, FLANGE_Z0]) cylinder(d=4, h=FLANGE_T + 1, $fn=32);
            }
            difference() {
                translate([0, 0, FLANGE_Z0 - 0.01]) difference() {
                    cylinder(r=FLANGE_RO + 0.1, h=0.31, $fn=180); cylinder(r=SKIRT_RI - 0.1, h=1, $fn=180); }
                for (a = [30:60:389]) rotate(a) translate([31.0, 0, FLANGE_Z0 - 1]) cylinder(d=4, h=FLANGE_T + 1, $fn=32);
            }
        }
    }
}

// Adapter (context): plain cylinders at the thread crest/minor, top at SEAT25 + t + (proud - AD_PROUD).
module m48_adapter25(t=0, proud=AD_PROUD) {
    translate([0, 0, RIM25 + proud - AD_H + t]) difference() {
        cylinder(d=AD_OD, h=AD_H, $fn=180); translate([0, 0, -1]) cylinder(d=41.19, h=AD_H + 2, $fn=180);
    }
}

// v2.5 eyepiece insert. Print COLLAR TOP DOWN (eyepiece shoulder on the bed), thread up, no supports.
INS25_TH_L = 5.0;   // v2.5b: 4 -> 5 = full adapter height (the author: ~2 more threads available)
INS25_COLLAR_D = 50; INS25_TS_Z = 5.0;   // thumbscrew axis above the collar bottom (v2.5b 3.6; v2.5d centred in the 10 collar)
INS25_BAND_Z = 3.0;                                         // (v2.5b) brass-band groove centre above the collar bottom
// v2.5d (2026-11-15, the author): the brass band wouldn't settle fully into the v2.5b groove (drawn Ø33.4 x 7.3 -> only
// 0.78 radial for a 0.7 band, and small holes print ~0.4 under on Ø). Groove now Ø34.6 (1.38 radial, ~1.2 printed)
// x 8.0 tall (band 7.0). Top edge kept at 6.65 (same entry lip), grown 0.7 downward into the thread section (wall to
// the M42 root still ~3.2). 45-deg cone under it so the ceiling prints without supports (collar-top-down).
// v2.5d +3: The author asked for the collar 3 mm taller (EP25_X 7 -> 10; the eyepiece reportedly focuses further out and
// the M4 heat-sets were hard to set so close to the collar bottom). Groove now sits wholly in the collar: 1.0 .. 9.0,
// 1.0 lip above it (was 0.35); thumbscrews at 5.0 (insert pocket 2.2 from both collar faces, was 0.8 from the bottom).
INS25_GD = 34.6; INS25_GH = 8.0; INS25_G_TOP = EP25_X - 1.0;
module eyepiece_insert25(t=0, c=M42_CLR) {
    z0 = SEAT25 + t;                                        // collar bottom = adapter top (camera-face plane)
    difference() {
        union() {
            translate([0, 0, z0]) cylinder(d=INS25_COLLAR_D, h=EP25_X, $fn=180);
            translate([0, 0, z0 - INS25_TH_L]) thread_male(m42_male(c), 0.75, INS25_TH_L + 0.01, 180);   // prints at the top: no lead-in needed
        }
        translate([0, 0, z0 - INS25_TH_L - 1]) cylinder(d=BARREL_BORE, h=INS25_TH_L + EP25_X + 2, $fn=120);
        translate([0, 0, z0 + INS25_G_TOP - INS25_GH]) cylinder(d=INS25_GD, h=INS25_GH, $fn=120);   // brass band (v2.5d)
        translate([0, 0, z0 + INS25_G_TOP - INS25_GH - (INS25_GD - BARREL_BORE)/2 + 0.01])
            cylinder(d1=BARREL_BORE, d2=INS25_GD, h=(INS25_GD - BARREL_BORE)/2, $fn=120);            // print-side 45-deg ceiling
        for (a = SLOT_ANG) rotate(a) translate([INS25_COLLAR_D/2 + 0.01, 0, z0 + INS25_TS_Z]) rotate([0, -90, 0]) {
            insert_hole(4, 0); cylinder(d=4.4, h=12, $fn=24);
        }
        translate([0, 0, z0 + EP25_X - 0.5]) cylinder(d1=BARREL_BORE, d2=BARREL_BORE + 1.0, h=0.51, $fn=120);   // barrel entry chamfer
    }
}
// Thread coupons: crown thread ring (print rim-down like the drawtube) and a short insert thread plug.
module m48_coupon(c) {
    difference() { cylinder(d=CROWN25_OD, h=6, $fn=180);
        translate([0, 0, -0.5]) m48_female_cut(c, 7);
        translate([0, 0, -0.01]) cylinder(r1=24.4 + c, r2=23.6 + c, h=0.61, $fn=180);
        for (k = [0:round((c - 0.30)/0.05) - 1]) rotate(k*8) translate([CROWN25_OD/2 - 0.6, -0.75, -1]) cube([2, 1.5, 8]); }   // ticks: 1/2/3 = 0.35/0.40/0.45
}
module m42_coupon(c) {
    difference() { union() { cylinder(d=46, h=2, $fn=180); translate([0, 0, 2]) thread_male(m42_male(c), 0.75, 4, 180); }
        translate([0, 0, -1]) cylinder(d=34, h=10, $fn=120);
        for (k = [0:round((c - 0.05)/0.05) - 1]) rotate(k*8) translate([23 - 0.6, -0.75, -1]) cube([2, 1.5, 4]); }   // ticks: 1/2/3 = 0.10/0.15/0.20
}

// =====================================================================================================================
// v2.7 (2026-11-15): NEMA stepper replaces the 28BYJ-48. Two motors, one design (-D MOTOR27="nema14" | "nema17p"):
//   nema14  : YEJMKJ 35x29, 35 sq, M3 x4 on 26, pilot 22 x 1.6, body 28.2, shaft 5 / D 4.5 x 16.5, 20.5 long,
//             0.6 A, 4.5 ohm, 12 Ncm, 130 g (owned, bought 2026-11-14)
//   nema17p : StepperOnline 17HS08-1004S pancake, 42.3 sq, M3 x4 on 31, pilot 22 x 2, body 20.5, shaft 5 / D 4.5,
//             20 +-1 long, 1.0 A, 3.7 ohm, 16 Ncm, 140 g
// A square motor cannot sit at the old CD 42: its inner face would be inside the collar (r 32.2). So the pinion grows
// until the motor's inner face clears the collar; the nut (z72) and everything above the frame are unchanged.
//   nema14 : z30 -> CD 51, ratio 2.4,  inner face r 33.5 (1.3 to the collar), 0.833 mm focus per motor turn
//   nema17p: z38 -> CD 55, ratio 1.89, inner face r 33.85 (1.65),               1.053 mm focus per motor turn
// Pinion tip radius toward the axis stays r 35 (= v2.6), so every nut-top clearance (snap-ring tabs, key) carries over.
// No top journal: the motor bearings carry the pinion (gear loads ~1-3 N). The arm only carries the overtravel stop
// now; it is routed beside the pinion and the pinion top is trimmed 1.0 mm (1.1 mm under the arm).
// Motor face on the plate underside, pilot in a 22.3 recess (sets the CD), 4x M3x5 button heads (ISO 7380) down through
// 1.6 mm counterbores: 2.1 mm of thread in the motor (its holes are 2.5 min deep).
MOTOR27 = "nema17p";   // 2026-11-15: The author picked the pancake (owned; fits both body models)
function m27(k) = let(T = MOTOR27 == "nema17p"
        ? [["S", 42.3], ["HP", 31], ["PIL_D", 22], ["PIL_H", 2.0], ["BODY", 20.5], ["SHAFT", 21], ["FLAT", 4.5], ["Z", 38]]
        : [["S", 35.0], ["HP", 26], ["PIL_D", 22], ["PIL_H", 1.6], ["BODY", 28.2], ["SHAFT", 21], ["FLAT", 4.5], ["Z", 30]])
    T[search([k], T)[0]][1];                                  // SHAFT = longest within tolerance (sets the bore depth)
PIN27 = m27("Z"); CD27 = GEAR_M*(GEAR_Z + PIN27)/2; PR27 = GEAR_M*(PIN27/2 + 1);
M27_S = m27("S"); M27_HP = m27("HP");
PLATE27_T = 4.5; PLATE27_Z0 = PLATE_Z1 - PLATE27_T;          // motor face (z -27)
// v2.7b (2026-11-18, the author): travel 8 -> 15 for v2.7 only. The author ran the nut out by hand to ~t 17 (mesh < 1 mm) and it
// jogged stable. At t 15: nut thread (6.35 of its 11) still 5 mm (2.5 turns) on the cup thread (ends at z 0); key rib
// stays in its slot; tube 16 mm in the stator bore but the upper O-ring (TG_Z -7.5) leaves the bore above t ~10.5
// (re-enters over the 1 mm entry chamfer). Bottom stop unchanged.
TRAVEL27 = TRAVEL + 7;
TOP27_Z0 = NUT_Z0 + NUT_H + TRAVEL27 + 1.6; TOP27_Z1 = TOP27_Z0 + 3;   // overtravel tab 1.6 above the nut at t = TRAVEL27
// Pinion: bottom as v2.7; top 0.1 short of the nut top at full travel, so it still clears the arm by 1.1 (was 1.1 at the
// drawn seat) when pressed only to 1.6 above the plate (the author's real seat, drawn 1.0). Face 21 -> 27.4.
PIN27_Z0 = NUT_Z0 - 1.5; PIN27_Z1 = NUT_Z0 + NUT_H + TRAVEL27 - 0.1;
M3B_CB_D = 6.2; M3B_CB_H = 1.6;                               // ISO 7380 M3 button head: 5.7 x 1.65
POST27_W = 9; POST27_L = 12;
POST27_X0 = CD27 - POST27_W/2; POST27_Y0 = -(PR27 + 1.5 + POST27_L);   // beside the pinion, noon side
POST27_C = [POST27_X0 + POST27_W/2, POST27_Y0 + POST27_L/2];
echo(str("v2.7 ", MOTOR27, ": pinion z", PIN27, ", CD ", CD27, ", motor inner face r ", CD27 - M27_S/2,
         ", ratio ", GEAR_Z/PIN27, ", focus per motor turn ", CUP_TH_P*PIN27/GEAR_Z, " mm, full step ",
         1000*CUP_TH_P*PIN27/GEAR_Z/200, " um"));

module rsquare(s, r=3) { offset(r) square(s - 2*r, center=true); }

// v2.7a (2026-11-17): true single-D bore. The v2.7 cut used cube(center=true), which trimmed BOTH sides of the Ø5.15
// circle into a 4.6 double-flat slot: the shaft's round side (r 2.5) crushed into a flat at 2.3 and its real flat (2.0)
// never touched (the author: "no D acceptance", tight). Shaft: Ø5, D 4.5 (flat 2.0 from the axis).
// Drawn friction fit: Ø5 + c, D-across 4.5 + c - 0.05 (flat slightly snugger, so the D carries the torque).
// c from the 28BYJ coupon: +0.15 tight, +0.55 loose -> pick with f2_pinion27_bore_coupon (c 0.15 / 0.25 / 0.35).
PIN27_BORE_C = 0.25;   // STAND-IN until the coupon is tried on the 17HS08 shaft
module d_bore(c, h) {
    d = 5 + c; xf = 4.5 + c - 0.05 - d/2;                     // flat plane, measured from the axis
    intersection() { cylinder(d=d, h=h, $fn=48); translate([-d, -d, -1]) cube([d + xf, 2*d, h + 2]); }
}
// v2.7c (2026-11-22, the author: pinion wobbles on the shaft; no reaming a D): drafted press zone at the shaft tip, and a
// BLIND bore whose floor is the axial stop. The author measured the shaft tip 15.3 above the plate's top face; he wants the
// pinion to stop 1.0 above the plate (pry-tool gap for removal) = the drawn PIN27_Z0, so the bore is 14.3 deep and the
// shaft tip bottoms on its floor (the floor prints as a Ø5 bridge, so a little sag makes the gap slightly bigger, not smaller).
// Guide fit PIN27_GUIDE_C from the mouth, then the whole D (round + flat) drafts over PIN27_TAPER_L to PIN27_PRESS_C,
// held for the last 1.0 to the floor. All c values are STAND-INs: pick them with f2_pinion27_taper_coupon in PETG-GF.
PIN27_SHAFT_ABOVE = 15.3;   // measured, the author 2026-11-22: shaft tip above the top face of the motor plate
PIN27_GAP = 1.0;            // the author: pinion bottom to plate, room for a pry tool
assert(abs(PIN27_Z0 - (PLATE_Z1 + PIN27_GAP)) < 0.01, "pinion27: drawn seat must equal the pry gap");
PIN27_BORE_D = PIN27_SHAFT_ABOVE - PIN27_GAP;   // 14.3, blind: the shaft tip is the stop
PIN27_GUIDE_C = 0.20;  // snug slide, no rock. Coupon 1 (GF, 11-22): guide went on fine; the author: keep it (looser = wobble)
PIN27_PRESS_C = 0.12;  // the author 11-23: coupon 2, 1 notch (GF: seats fully, firm, pries off with a screwdriver; 2 notch too tight)
PIN27_TAPER_L = 3.5;   // the author: draft on the last 3-4 mm of the D
PIN27_PRESS_Z = PIN27_BORE_D - 1.0;   // 13.3: press size reached 1.0 before the floor
module d_bore_tapered(cg, cp, z_t1, h, tl=PIN27_TAPER_L) {
    z_t0 = z_t1 - tl;
    d_bore(cg, z_t0 + 0.01);
    hull() { translate([0, 0, z_t0]) d_bore(cg, 0.01); translate([0, 0, z_t1]) d_bore(cp, 0.01); }
    translate([0, 0, z_t1]) d_bore(cp, h - z_t1);
}
module pinion27() {
    rotate(MOTOR_ANG) translate([CD27, 0, PIN27_Z0]) difference() {
        linear_extrude(PIN27_Z1 - PIN27_Z0) gear2d(GEAR_M, PIN27);
        translate([0, 0, -0.01]) d_bore_tapered(PIN27_GUIDE_C, PIN27_PRESS_C, PIN27_PRESS_Z, PIN27_BORE_D + 0.01);
        translate([0, 0, -0.01]) cylinder(d1=6.2, d2=5.0, h=0.6, $fn=32);   // lead-in
    }
}

module motor_frame_base27() {
    zc0 = -CUP_L; ez0 = zc0 - EAR_DROP;
    difference() {
        union() {
            translate([0, 0, zc0]) cylinder(r=CUP_TH_MAJ/2 - CUP_TH_D + 4, h=PLATE_Z1 - zc0);
            translate([-EAR_W/2, CUP_TH_MAJ/2 - 3, ez0]) cube([EAR_W, EAR_Y1 - (CUP_TH_MAJ/2 - 3), EAR_Z1 - ez0]);
            rotate(MOTOR_ANG) translate([0, 0, PLATE27_Z0]) linear_extrude(PLATE27_T) hull() {
                translate([CUP_TH_MAJ/2 - 1, -12]) square([1, 24]);
                translate([CD27, 0]) rsquare(M27_S + 2);
                translate([POST27_X0 - 1, POST27_Y0 - 1]) square([POST27_W + 2, POST27_L + 2]);
            }
        }
        translate([0, 0, zc0 - EAR_DROP - 1]) cylinder(r=CUP_TH_MAJ/2 - CUP_TH_D + 0.15, h=PLATE_Z1 - zc0 + EAR_DROP + 2);
        translate([-0.75, CUP_TH_MAJ/2 - 3, ez0 - 1]) cube([1.5, EAR_Y1, EAR_Z1 - ez0 + 2]);       // clamp split
        translate([-EAR_W, EAR_SY, EAR_SZ26]) rotate([0, 90, 0]) cylinder(d=P_hardware_m4_clear, h=2*EAR_W, $fn=24);
        translate([EAR_W/2 + 0.01, EAR_SY, EAR_SZ26]) rotate([0, -90, 0]) insert_hole(4, 0);   // M4 heat-set (as v2.6)
        rotate(MOTOR_ANG) {
            translate([CD27, 0, PLATE27_Z0 - 1]) cylinder(d=22.3, h=m27("PIL_H") + 0.3 + 1, $fn=96);   // pilot recess
            translate([CD27, 0, PLATE27_Z0 - 1]) cylinder(d=9, h=PLATE27_T + 2, $fn=48);                // shaft
            for (sx = [-1, 1], sy = [-1, 1]) translate([CD27 + sx*M27_HP/2, sy*M27_HP/2, 0]) {
                translate([0, 0, PLATE27_Z0 - 1]) cylinder(d=3.4, h=PLATE27_T + 2, $fn=24);
                translate([0, 0, PLATE_Z1 - M3B_CB_H]) cylinder(d=M3B_CB_D, h=M3B_CB_H + 1, $fn=40);
            }
            translate([POST27_C[0], POST27_C[1], PLATE27_Z0 - 1]) cylinder(d=P_hardware_m4_clear, h=PLATE27_T + 2, $fn=24);
            translate([POST27_X0 - 0.15, POST27_Y0 - 0.15, PLATE_Z1 - 0.6]) cube([POST27_W + 0.3, POST27_L + 0.3, 1]);
        }
    }
}

module motor_frame_arm27() {
    rotate(MOTOR_ANG) difference() {
        union() {
            translate([POST27_X0, POST27_Y0, PLATE_Z1 - 0.5]) cube([POST27_W, POST27_L, TOP27_Z1 - PLATE_Z1 + 0.5]);
            hull() {
                translate([POST27_X0, POST27_Y0, TOP27_Z0]) cube([POST27_W, POST27_L, TOP27_Z1 - TOP27_Z0]);
                translate([STOP_P[0], STOP_P[1], TOP27_Z0]) cylinder(r=2, h=TOP27_Z1 - TOP27_Z0, $fn=24);
            }
        }
        translate([POST27_C[0], POST27_C[1], PLATE_Z1 - 0.5 - 0.01]) insert_hole(4, 0.5);
    }
}

module nema_dummy27() {      // body + pilot + shaft + lead/connector exit on the outboard (+X) face
    rotate(MOTOR_ANG) translate([CD27, 0, PLATE27_Z0]) {
        translate([0, 0, -m27("BODY")]) linear_extrude(m27("BODY")) rsquare(M27_S, 2.5);
        translate([0, 0, -0.01]) cylinder(d=m27("PIL_D"), h=m27("PIL_H"), $fn=64);
        intersection() { cylinder(d=5, h=m27("SHAFT"), $fn=32); cube([m27("FLAT"), 10, 60], center=true); }
        translate([M27_S/2, -7, -m27("BODY")]) cube([8, 14, 9]);
    }
}
module m3b_screws27() { rotate(MOTOR_ANG) for (sx = [-1, 1], sy = [-1, 1])
    translate([CD27 + sx*M27_HP/2, sy*M27_HP/2, PLATE_Z1 - M3B_CB_H]) {
        cylinder(d=5.7, h=1.65, $fn=24); translate([0, 0, -5]) cylinder(d=3, h=5, $fn=16); } }
module motor_frame27() { motor_frame_base27(); motor_frame_arm27(); }
