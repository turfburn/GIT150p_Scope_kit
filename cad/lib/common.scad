// Shared modules for the author's telescope prints. All dimensions in mm.
// include <../lib/params.scad> first (generated from measurements.json by tools/build.py).

// Unknown measurement -> draft default, loudly. build.py collects "DRAFT:" echoes into the report.
function need(v, fallback, name) =
    is_undef(v) ? fallback : v;
module flag_draft(v, fallback, name) {
    if (is_undef(v)) echo(str("DRAFT: ", name, " unknown, using ", fallback, " mm"));
}

// Snap-on C-clip around a rod (strut stops, shroud hooks). Axis = Z.
module c_clip(rod_d, length, wall=2.6, clearance=0.25, open_frac=0.80, lead=1.6) {
    ri = (rod_d + clearance)/2; ro = ri + wall; mouth = rod_d*open_frac;
    difference() {
        cylinder(r=ro, h=length);
        translate([0,0,-1]) cylinder(r=ri, h=length+2);
        translate([0,0,-1]) linear_extrude(length+2)
            polygon([[0,-mouth/2],[ro+1,-(mouth/2+lead)],[ro+1,mouth/2+lead],[0,mouth/2]]);
    }
}

// Heat-set insert pocket along +Z from z=0 (subtract it). size = 4 or 5.
module insert_hole(size=4, extra=1) {
    d = size==5 ? P_hardware_m5_insert_hole : P_hardware_m4_insert_hole;
    h = size==5 ? P_hardware_m5_insert_depth : P_hardware_m4_insert_depth;
    translate([0,0,-0.01]) cylinder(d=d, h=h+extra, $fn=48);
    translate([0,0,-0.01]) cylinder(d1=d+0.8, d2=d, h=0.6, $fn=48);   // lead-in chamfer
}

// SHCS clearance + counterbore along +Z, head at z=0 going down to -cb.
module shcs_hole(size=4, length=30, cb=4.5) {
    dc = size==5 ? P_hardware_m5_clear : P_hardware_m4_clear;
    dh = (size==5 ? 8.5 : P_hardware_m4_head_d) + 0.6;
    translate([0,0,-0.01]) cylinder(d=dc, h=length, $fn=40);
    translate([0,0,-cb]) cylinder(d=dh, h=cb+0.01, $fn=40);
}

// Vixen-style dovetail cross-section (2D, XY). Narrow face at y=0 (toward the tube), wide face at y=-h.
module vixen_profile(clear=0) {
    n = P_dovetail_vixen_narrow/2 + clear; w = P_dovetail_vixen_wide/2 + clear; h = P_dovetail_vixen_h;
    polygon([[-n, clear], [n, clear], [w, -h - clear], [-w, -h - clear]]);
}

// Synta/Vixen finder-shoe female slot (2D, XY), floor at y=0, opening at y=depth.
module synta_slot_2d(clear=0.2) {
    f = P_finder_shoe_floor_w/2 + clear; d = P_finder_shoe_depth;
    t = f - d/tan(P_finder_shoe_wall_deg);
    polygon([[-f, 0], [f, 0], [t, d + 0.01], [-t, d + 0.01]]);
}

// Annular sector (2D) from angle a0 to a1 (degrees, CCW, 0 = +X).
module arc2d(r_in, r_out, a0, a1, step=2) {
    n = max(2, ceil((a1-a0)/step));
    pts_out = [for (i=[0:n]) let(a=a0+(a1-a0)*i/n) [r_out*cos(a), r_out*sin(a)]];
    pts_in  = [for (i=[n:-1:0]) let(a=a0+(a1-a0)*i/n) [r_in*cos(a),  r_in*sin(a)]];
    polygon(concat(pts_out, pts_in));
}

// Raised/engraved label on the XY plane.
module label(txt, size=4, depth=0.6) {
    linear_extrude(depth) text(txt, size=size, halign="center", valign="center",
                               font="Liberation Sans:style=Bold");
}
