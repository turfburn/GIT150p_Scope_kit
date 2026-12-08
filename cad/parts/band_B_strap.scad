// Tube band half B + a velcro STRAP LOOP for the SV241 cable bundle (the author 2026-12-07). PRINT PART, printed flat as before
// (side face on the bed, like the original band_B.stl).
// Base: stl/guider/band_B.stl (2026-11-13, no CAD source; band_A/band_A_guider_shifted are the other half). Frame of
// that mesh: tube axis = Z (band 45 wide, z 0..45), centre at the origin, band inner R 91.3, wall to R 94.8..95.8.
// The screw-clamp ear (2x M4 through Y) is at 180 deg; the hinge is at 0/360; half B is the y < 0 half.
// Position (the author: "about the same distance from the screw clamp point as we moved the other screw mount for the
// dovetail" on the upper band): band_A_guider_shifted's guider boss is centred at 142.73 deg, 37.27 deg from the ear.
// The loop sits the same 37.27 deg from the ear on this half: 217.27 deg (~61 mm of arc along the band's outside).
// Loop: a bar across the band width, standing off the outside, with a tunnel running AROUND the band (tangent), so the
// strap wraps a bundle lying along the tube (the SV241's leads run up the tube). Tunnel 26 wide (along the tube) x 4 high:
// the strap width is a STAND-IN (fits a 20-25 strap). The tunnel roof prints as a ~4.5 bridge; no supports.
// @variant default:      (loop only; the plate script adds the band)

STRAP_ANG = 180 + (180 - 142.73);          // 217.27: mirror of the shifted guider boss across the clamp ear
SLOT_W = 26;                                 // tunnel width along the tube (STAND-IN strap ~20-25 wide)
SLOT_H = 4.0;                                // tunnel height off the band surface (strap ~2 thick)
BAR_T = 3.2;                                 // bar thickness over the tunnel
LOOP_L = 12;                                 // loop length around the band (tangent)
R_OUT = 95.8;                                // band outside here (94.8 / 95.8 step at ~218 deg: the floor is the band itself)
R_IN = 93.5;                                 // the loop's base runs this far into the 3.5 wall
BAND_W = 45;
CH = 1.2;                                    // edge chamfers where the strap bends round the bar

r_top = R_OUT + SLOT_H + BAR_T;              // 103.0, under the clamp ear's 109

module loop() {
    rotate([0, 0, STRAP_ANG]) difference() {
        // block in local coords: x radial, y tangent, z along the tube; chamfered on the outer edges
        hull() {
            translate([R_IN, -LOOP_L/2, 0]) cube([r_top - CH - R_IN, LOOP_L, BAND_W]);
            translate([R_IN, -LOOP_L/2 + CH, 0]) cube([r_top - R_IN, LOOP_L - 2*CH, BAND_W]);
        }
        // tunnel (its floor is the band's own outside)
        translate([R_IN - 1, -LOOP_L/2 - 1, (BAND_W - SLOT_W)/2])
            cube([R_OUT + SLOT_H - R_IN + 1, LOOP_L + 2, SLOT_W]);
    }
}

// band_B.stl is full of slivers (~3200 edges under 1 um) and CGAL (OpenSCAD 2021) won't union it. So this file renders
// the LOOP only (base sunk 2.3 into the wall), and tools/plates_band_strap.py joins it to the band mesh: the two
// overlapping closed bodies go into one slicer object, which the slicer merges layer by layer. -D GHOST=true shows the band.
GHOST = false;
loop();
if (GHOST) %import("../reference_stl/band_B.stl", convexity=8);
echo(str("BAND_B_STRAP: loop at ", STRAP_ANG, " deg (", (STRAP_ANG - 180), " from the clamp ear), tunnel ", SLOT_W, " x ", SLOT_H,
         ", bar top R ", r_top, ", arc from the ear centre ", round(PI*R_OUT*(STRAP_ANG - 180)/180), " mm"));
