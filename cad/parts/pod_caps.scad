// Button pod keycaps + knob, TWO-COLOUR (2026-11-21): glow PLA body, black Rapid PLA+ icon inlaid flush in the face.
// Built per key by tools/plates_pod_caps.py (-D key="N" -D which="body" | "inlay"; key="KNOB"; which="coupon").
// Print orientation: FACE DOWN (rotate 180 about x, face on z = 0), no supports. Body and inlay share the transform.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
include <../lib/pod_caps.scad>
key = "N";
which = "body";
top = key == "KNOB" ? KNOB_TOP : CAP_TOP;
if (which == "coupon") cross_coupon();
else rotate([180, 0, 0]) translate([0, 0, -top]) {
    if (key == "KNOB") { if (which == "body") knob_body2(); else knob_inlay2(); }
    else { if (which == "body") cap_body(key); else cap_inlay(key); }
}
