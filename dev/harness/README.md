# Harness

Runs the widget in plasmawindowed on a virtual X display, to click through it with xdotool and screenshot
it without touching a real desktop.

    docker build -t tiledstart-harness dev/harness
    docker run -d --name tsh -v "$PWD/dev/harness":/h:ro,Z -v "$PWD/package":/pkg:ro,Z tiledstart-harness /h/start.sh
    docker exec tsh bash -c 'DISPLAY=:1 xdotool mousemove 80 80 click 1; sleep 3; /h/open.sh'
    docker exec tsh bash -c 'DISPLAY=:1 import -window root /home/t/s.png' && docker cp tsh:/home/t/s.png .

The panel button is the 160x160 window at the top left; open.sh resizes the popup it opens to 1400x900.
QML console output is in /home/t/applet.log.
