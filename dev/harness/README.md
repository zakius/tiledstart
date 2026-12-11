# Harness

Runs the widget in plasmawindowed on a virtual X display, to click through it with xdotool and screenshot
it without touching a real desktop.

    docker build -t tiledstart-harness dev/harness
    docker run -d --name tsh -v "$PWD/dev/harness":/h:ro,Z -v "$PWD/package":/pkg:ro,Z tiledstart-harness /h/start.sh
    docker exec tsh bash -c 'DISPLAY=:1 xdotool mousemove 80 80 click 1; sleep 3; /h/open.sh'
    docker exec tsh bash -c 'DISPLAY=:1 import -window root /home/t/s.png' && docker cp tsh:/home/t/s.png .

The panel button is the 160x160 window at the top left; open.sh resizes the popup it opens to 1400x900.
QML console output is in /home/t/applet.log.

- The widget's config is in `/home/t/.config/plasmawindowedrc` (`[Applets][4][Configuration][Appearance]` and so
  on), not in `plasmawindowed-appletsrc`. Write it with plasmawindowed stopped, then start it as start.sh does.
- plasmawindowed has no Configure entry. To open the settings dialog, run a copy of the package with
  `Timer { interval: 4000; running: true; onTriggered: Plasmoid.internalAction("configure").trigger() }` in
  main.qml's root.
- Frame timings: start plasmawindowed with
  `QT_LOGGING_RULES='qt.scenegraph.time.renderloop.debug=true'`. The harness renders with llvmpipe, so the GPU
  work shows as `swap=` time.
