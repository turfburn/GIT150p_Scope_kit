// v2 assembly view (not a print). -D t=0..8, -D mode="camera"|"eyepiece", -D section=true, -D context=true
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
t = 2; mode = "camera"; section = false; context = true;
module all() {
    color("dimgray") stator();
    color("steelblue") nut(t);
    color("orange") drawtube(t);
    color("purple") snap_ring(t);
    if (mode == "camera") { color("silver") camera_ring(t); color("darkslategray", 0.35) camera_dummy(t); }
    else { color("tan") eyepiece_insert(t); color("darkslategray", 0.35) eyepiece_dummy(t); }
    color("gold") pinion();
    color("lightgray") motor_frame();
    color("green", 0.5) motor_dummy();
    if (context) { color("indianred", 0.35) boss_context(); color("white", 0.25) tube_context(); }
}
if (section) difference() { all(); translate([-150, -300, -250]) cube([300, 300, 400]); } else all();
