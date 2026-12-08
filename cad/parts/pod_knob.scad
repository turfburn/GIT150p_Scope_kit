// Button pod knob, PETG-GF. Prints bottom face down (as modelled), no supports. Press onto the knurled shaft.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/pod.scad>
translate([-KNOB[0], -KNOB[1], -KNOB_Z0]) knob();
