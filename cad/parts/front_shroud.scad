// Front light shroud (dew-shield style) for the Virtuoso GTi 150P top ring (2026-11-28, DRAFT r4 2026-11-29: tab catch).
// Stops street-light flare: lamp light entering the tube mouth lands on the inside wall opposite the focuser, which
// the camera sees. A 200 mm flared sleeve above the rim keeps that wall dark for lamps more than ~43 deg off axis
// (a straight 200 mm sleeve: ~40 deg).
// Fit: copied from the author's printed Bahtinov mask (bahtinov_mask.STL, measured 2026-11-28): six plug tabs drop into
// the top ring, each carrying one of the mask's TPU sleeves (bahtinov_flexible_part.STL, 27.9 x 8.6 x 10, reused
// unchanged). The author: all six sleeves on, good fit. The shroud's bottom face sits on the rim like the mask plate.
// Ring inside diameter is NOT measured: ~170 is inferred from the TPU sleeve outer face (r 85). The sleeve wall sits
// out on the rim face (outer face at ring ID + 2 x 5 mm = 180), so the flat base indexes the depth. The mask doesn't
// plug into the shroud's front (the flare makes it ~211 there); fit the mask straight onto the scope, shroud off.
// Frame: z = 0 is the rim plane, +z toward the sky; tabs go z -TAB_L..0 into the tube.
// Print: wide (front) end down on the bed, tabs up. Walls lean in 5 deg; the lip and baffles carry 45 deg cones
// underneath, so no supports. Matte black PETG. Brim recommended.
// @variant shroud:   -D which="shroud"
// @variant fit_ring: -D which="fit_ring"
// @variant shroud150: -D which="shroud" -D L=150 -D DRAFT=1.5

which = "shroud";

// ---- fit (from the mask files) ----
TAB_N   = 6;      // tabs every 60 deg, first at 30 deg (as on the mask)
TAB_A0  = 30;
TAB_RI  = 79.0;   // tab inner radius  (mask: 78.98)
TAB_RO  = 83.0;   // tab outer radius  (mask: 83.0)
TAB_HA  = 7.05;   // half-angle to the centre of each rounded end (end x 9.94 at r ~81 -> 11.94 extreme)
TAB_L   = 10.0;   // tab length below the rim (mask: 10, matches the 10 mm TPU sleeve)
// Catch (r4, 2026-11-29, the author): the TPU sleeve has a rounded ridge on its outer inside wall (0.67 high, z 6.06-8.94
// in the mask frame) that clicks into a V-groove across each mask tab's outer face. Copied from bahtinov_mask.STL:
// two flat flanks meeting in a straight apex chord 82.3 from the axis, 4.5 below the plate, flanks reaching r 83 at
// +-1.5 mm (0.7 deep at the tab centre, running out to nothing at the tab ends).
CATCH_Z = 4.5;    // groove apex depth below the rim plane (mask: plate face z 3, apex z 7.5)
CATCH_U = 82.3;   // apex chord distance from the axis, along the tab's centre line (mask: 82.30)
CATCH_H = 1.5;    // flank half-height where it meets r TAB_RO (mask: z 6.0..9.0)
RING_R  = 85.0;   // top-ring inside radius. INFERRED (TPU sleeve outer r 85.0); caliper the ring ID to confirm
RIM_W   = 5.0;    // flat rim face outside the ring ID the shroud may sit on (the author 2026-11-28: "solid 5+ mm")
LIP_RI  = 79.0;   // base inner radius = tab inner face (ID 158 > 150 aperture)
LIP_T   = 3.0;    // base thickness (mask plate: 3.0). The base is one flat ring r LIP_RI..RING_R+RIM_W on the rim
                  // face: tabs innermost, sleeve wall outermost (its outer face at the rim's 5 mm edge)
LIP_PT  = 1.6;    // 45 deg support plate under the base (normal thickness)

// ---- sleeve ----
L       = 200;    // sleeve height above the rim (the author 2026-11-28). shroud150 variant (11-29): 150, draft 1.5, in case 200 hits the finder
DRAFT   = 5;      // outward flare, deg (the author 2026-11-28)
WALL    = 1.2;    // horizontal wall thickness (3 x 0.4 lines, PETG-GF; the author r3). STAND-IN: raise if it feels floppy
BEAD_W  = 2.0;    // stiffening bead at the front rim: extra radial thickness
BEAD_H  = 6.0;    //   and height
BAFFLES = L == 200 ? [70, 140] : [round(L/3), round(2*L/3)];  // baffle heights above the rim (knife edge). r3: two (the author); 150 -> 50 / 100
BAF_D   = 5.0;    // r3: baffle depth, radially in from the wall (small lip that kills grazing glare down the wall)
BAF_RMIN = 83.0;  // never closer to the axis than this (ID 166: clear of the 150 beam + field)
BAF_T   = 1.2;    // baffle plate thickness (normal to the 45 deg cone)
FIT_H   = 15;     // fit_ring variant: sleeve height kept (test the tabs and the seat on the rim, ~25 g)

$fn = 240;

function r_in(z) = RING_R + RIM_W - WALL + z * tan(DRAFT);   // sleeve inside radius at height z

module tab2d() {
    union() {
        arc2d(TAB_RI, TAB_RO, -TAB_HA, TAB_HA, 0.5);
        for (s = [-1, 1]) rotate(s * TAB_HA) translate([(TAB_RI + TAB_RO) / 2, 0]) circle(d = TAB_RO - TAB_RI, $fn = 48);
    }
}

module arc2d(r_in, r_out, a0, a1, step = 2) {
    n = max(2, ceil((a1 - a0) / step));
    polygon(concat([for (i = [0:n]) let(a = a0 + (a1 - a0) * i / n) [r_out * cos(a), r_out * sin(a)]],
                   [for (i = [n:-1:0]) let(a = a0 + (a1 - a0) * i / n) [r_in * cos(a), r_in * sin(a)]]));
}

module tabs() {
    for (k = [0:TAB_N - 1]) rotate(TAB_A0 + 360 * k / TAB_N)   // tab2d is centred on +X
        difference() {
            translate([0, 0, -TAB_L]) linear_extrude(TAB_L + 0.01) tab2d();
            catch_cut();
        }
}

// V-groove across the tab's outer face for the TPU sleeve's ridge: a prism along the tangent (Y), section in (r, z)
module catch_cut() {
    k = CATCH_H / (TAB_RO - CATCH_U);          // dz per mm of r along a flank
    u1 = TAB_RO + 1.5;
    rotate([90, 0, 0]) linear_extrude(height = 30, center = true)
        polygon([[CATCH_U, -CATCH_Z], [u1, -CATCH_Z + (u1 - CATCH_U) * k], [u1, -CATCH_Z - (u1 - CATCH_U) * k]]);
}

// Half-section profile (r, z), revolved.
module profile(h) {
    // sleeve wall
    polygon([[r_in(0), 0], [r_in(0) + WALL, 0], [r_in(h) + WALL, h], [r_in(h), h]]);
    // bottom lip: flat on the rim plane, 45 deg cone above it back to the wall (overhang when printed inverted)
    // r3: flat 3 mm base + a thin 45 deg plate under it (was a solid wedge, ~43 cm3); closed void between them
    polygon([[LIP_RI, 0], [r_in(0) + 0.01, 0], [r_in(LIP_T) + 0.01, LIP_T], [LIP_RI, LIP_T]]);
    let(hc = LIP_T + (r_in(0) - LIP_RI) / (1 - tan(DRAFT)), dz = LIP_PT * sqrt(2))
    polygon([[LIP_RI, LIP_T - dz], [r_in(hc - dz) + 0.01, hc - dz], [r_in(hc) + 0.01, hc], [LIP_RI, LIP_T]]);
    if (h >= L) {
        // front stiffening bead (outside)
        polygon([[r_in(L - BEAD_H) + WALL - 0.01, L - BEAD_H - BEAD_W], [r_in(L - BEAD_H) + WALL + BEAD_W, L - BEAD_H],
                 [r_in(L) + WALL + BEAD_W, L], [r_in(L) + WALL - 0.01, L]]);
        // baffles: flat face toward the scope, 45 deg cone toward the sky (the bed side when printed)
        // baffles: thin 45 deg cone plates, knife edge at BAF_RI, rising toward the sky to meet the wall
        // printed front-down, each plate grows from the wall upward and inward at 45 deg: no supports
        for (zb = BAFFLES) let(ri = max(BAF_RMIN, r_in(zb) - BAF_D), hc = (r_in(zb) - ri) / (1 - tan(DRAFT)),
                               dz = BAF_T * sqrt(2))
            polygon([[ri, zb - dz], [r_in(zb + hc - dz) + 0.01, zb + hc - dz],
                     [r_in(zb + hc) + 0.01, zb + hc], [ri, zb]]);
    }
}

module body(h) {
    rotate_extrude() profile(h);
    tabs();
}

echo(str("FRONT_SHROUD: ", which, ", L ", L, ", draft ", DRAFT, ", ID at rim ", 2 * r_in(0), ", ID at front ",
         2 * r_in(L), ", OD at front ", 2 * (r_in(L) + WALL + BEAD_W), ", baffle IDs ",
         [for (zb = BAFFLES) 2 * max(BAF_RMIN, r_in(zb) - BAF_D)]));
echo("DRAFT: ring ID 170 inferred from the TPU sleeve (caliper the top ring)");

// Output in print orientation: front end on the bed, tabs up.
if (which == "shroud")
    translate([0, 0, L]) mirror([0, 0, 1]) body(L);
else if (which == "fit_ring")
    translate([0, 0, FIT_H]) mirror([0, 0, 1]) body(FIT_H);
