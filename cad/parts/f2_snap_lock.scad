// Focuser v2.3g snap-ring lock key: pushed into the ring gap between the two pull tabs after the ring is seated, so the
// ring cannot close up and pop out of its groove. Snap fit: a flexible leg outside each tab hooks into a notch in the
// tab's outer face. Remove with a firm pull on the bar or by spreading the legs. PETG (springier than PLA for the legs).
// Print BAR DOWN (tongue up), no supports. hd = catch depth: h20 0.20, h25 0.25, h30 0.30 mm.
// @variant h20: -D hd=0.20
// @variant h25: -D hd=0.25
// @variant h30: -D hd=0.30
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
hd = 0.25;
ZTOP = CR_Z0 + CR_T + GR_LAND + LUG_UP + KEY_BAR_T;
rotate([180, 0, 0]) translate([0, 0, -ZTOP]) snap_lock(0, 0.05, hd);
