#!/bin/bash
# Resizes the applet popup (a 160x160 window that isn't the "Tiled Start" one) to 1400x900.
export DISPLAY=:1
for w in $(xdotool search --name ''); do
    [ "$(xdotool getwindowname $w)" = "Tiled Start" ] && continue
    xdotool getwindowgeometry $w 2>/dev/null | grep -q 'Geometry: 160x160' && xdotool windowsize $w 1400 900 windowraise $w
done
sleep 2
