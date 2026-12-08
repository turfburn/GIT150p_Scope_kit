// Focuser v2.7 arm: post + overtravel stop only (no pinion journal). Print ARM DOWN, no supports. M4 insert in the post foot.
// @variant nema14:  -D MOTOR27="nema14"
// @variant nema17p: -D MOTOR27="nema17p"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate([180,0,0]) translate([0,0,-TOP27_Z1]) motor_frame_arm27();
