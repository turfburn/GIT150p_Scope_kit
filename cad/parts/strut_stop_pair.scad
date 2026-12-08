// One-piece strut stop PAIR: two C-clips joined by an arc bridge, so both struts get the identical stop
// (same print, same layers -> lengths match to ~1 layer). Shared camera/eyepiece stop for focuser v2.
// Snaps on by ROTATING the pair a few degrees about the tube axis: both clip mouths face the same tangential
// direction (+angle). Bridge runs on an arc centred on the tube axis (a straight chord could hit the tube).
// r3 (2026-11-30, the author: the bar stood ~1 in off the tube; fold the cable clips into it):
//   - LOW bar: the arc now runs BAR_GAP off the tube surface (was r 111.9-115.4 = ~19.5 off, outside the struts).
//     The clip at -90 deg has its mouth facing INTO the bar, and the strut sweeps through that space as the pair is
//     rotated on, so the bar's last ~17 deg there stays outboard (as r2) and ramps down to the low arc.
//   - 3 cord rings (camera USB, 5.5) built onto the bar's outer face at -45 / 0 / +45 deg (the middle half), axis
//     along the tube = parallel to the struts. Mouth faces +angle (along the bar), push the cord in from the side.
//     Replaces cable_clip.scad on this bar.
//   - Label moved off mid-span to +67 deg.
// Print standing (clip axis = Z) so the stop length is set by layer count. PETG / PLA+.
// @variant stop_21: -D L=21
// @variant stop_19: -D L=19
// @variant stop_23: -D L=23
// @variant stop_25: -D L=25
// @variant stop_18p76: -D L=18.76
include <../lib/params.scad>
include <../lib/common.scad>

L = 21;                       // stop length (gap filled on each strut)
wall = 2.6; open_frac = 0.80;
bridge_t = 3.5;               // radial thickness of the bridge
bridge_h = 6;                 // bridge height along the tube (ties the clips together)
BAR_GAP = 2.0;                // STAND-IN: bar inner face to the tube surface (the clips already reach to ~0.05 off it)
CABLE_D = 5.5; RING_C = 0.3; MOUTH = 4.4; RT = 1.8;   // as cable_clip.scad r2 (held the cord well)
RING_H = 8;                   // ring length along the tube
RING_A = [-45, 0, 45];        // middle half of the 180-deg bar, evenly spaced
LABEL_A = 67;
$fn = 120;

rod_d = P_ota_strut_d;
R = P_ota_strut_center_r;                                             // strut centre radius from tube axis
S = need(P_ota_strut_spacing, 120, "ota.strut_spacing");              // centre-to-centre of the two struts
flag_draft(P_ota_strut_spacing, 120, "ota.strut_spacing");
half = asin(min(1, S/2/R));                                           // half angle between struts (90 = opposite)
bridge_side = 0;   // 0: bridge arc on one side of the tube, 180: the other (pick the side away from the dovetail/arm)
ri = (rod_d + P_printer_snap_clearance)/2;
ro = ri + wall;

R_TUBE = P_ota_tube_od/2;
R_LO = R_TUBE + BAR_GAP;                  // low arc inner radius
R_HI = R + ro - 1;                        // outboard arc inner radius (r2 bar), clear of the strut's entry sweep
// strut entry sweep at the -half clip: strut centre ~ (ro + rod_d/2)/R rad before the clip, +- rod_d/2
A_SWEEP = (ro + rod_d/2 + rod_d/2 + 1.5)/R * 180/PI;   // ~11.5 deg + margin
A_HI_END = -half + A_SWEEP + 5;           // outboard arc up to here
A_LO_BEG = A_HI_END + 12;                 // ramp down over 12 deg
rb = (CABLE_D + RING_C)/2;
R_RING = R_LO + bridge_t + rb + RT - 0.6; // ring centre radius (ring wall fused 0.6 into the bar)

module clip_at(a) {
    rotate(a + bridge_side) translate([R, 0, 0])
        rotate(90)                                                    // mouth points tangentially (+angle direction)
            c_clip(rod_d, L, wall, P_printer_snap_clearance, open_frac);
}
module bar2d() {
    arc2d(R_HI, R_HI + bridge_t, -half, A_HI_END, 1);
    hull() { arc2d(R_HI, R_HI + bridge_t, A_HI_END - 1, A_HI_END, 0.5);
             arc2d(R_LO, R_LO + bridge_t, A_LO_BEG, A_LO_BEG + 1, 0.5); }
    arc2d(R_LO, R_LO + bridge_t, A_LO_BEG, half, 1);
}
module ring_at(a, solid=true) {
    rotate(a + bridge_side) translate([R_RING, 0, 0])
        if (solid) cylinder(r=rb + RT, h=RING_H, $fn=48);
        else translate([0, 0, -1]) {
            cylinder(r=rb, h=RING_H + 2, $fn=48);
            linear_extrude(RING_H + 2)                                // mouth toward +angle, 1.2 lead-in at the outside
                polygon([[-MOUTH/2, 0], [MOUTH/2, 0], [MOUTH/2, rb + RT - 1.2], [MOUTH/2 + 1.2, rb + RT + 0.01],
                         [-MOUTH/2 - 1.2, rb + RT + 0.01], [-MOUTH/2, rb + RT - 1.2]]);
        }
}
echo(str("STRUT_STOP_PAIR r3: L ", L, ", bar r ", R_LO, "-", R_LO + bridge_t, " (", BAR_GAP, " off the tube r ", R_TUBE,
         "), outboard r ", R_HI, " from ", -half, " to ", A_HI_END, " deg, ramp to ", A_LO_BEG, ", rings at ", RING_A,
         " centre r ", R_RING, " outer r ", R_RING + rb + RT));

difference() {
    union() {
        clip_at(-half); clip_at(half);
        rotate(bridge_side) linear_extrude(min(L, bridge_h)) bar2d();
        for (a = RING_A) ring_at(a);
        // label on the bar's outer face
        rotate(bridge_side + LABEL_A) translate([R_LO + bridge_t - 0.3, 0, min(L, bridge_h)/2]) rotate([90, 0, 90])
            linear_extrude(0.9) text(str(L), size=min(4, min(L, bridge_h)*0.65), halign="center", valign="center",
                                     font="Liberation Sans:style=Bold");
    }
    for (a = RING_A) ring_at(a, false);
    for (a = [-half, half]) rotate(a + bridge_side) translate([R, 0, -1]) cylinder(r=ri, h=L + 2);   // keep the bores clear
}
