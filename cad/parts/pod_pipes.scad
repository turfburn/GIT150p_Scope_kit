// Button pod light pipes (7 keys + knob), clear/natural PETG. Print as laid out, flanges down. Press up into the deck.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([0, 0, -(Z_W - PIPE_FL)]) pipes();
