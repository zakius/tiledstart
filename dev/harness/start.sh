#!/bin/bash
export HOME=/home/t DISPLAY=:1 QT_QPA_PLATFORM=xcb XDG_RUNTIME_DIR=/home/t/run
mkdir -p $HOME/run $HOME/.local/share/plasma/plasmoids && chmod 700 $HOME/run
ln -sfn /pkg $HOME/.local/share/plasma/plasmoids/com.github.zakius.tiledstart
Xvfb :1 -screen 0 1600x1000x24 &
sleep 1
eval $(dbus-launch --sh-syntax); echo "export DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS" > $HOME/env
kwin_x11 > $HOME/kwin.log 2>&1 &
sleep 2
QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES="*.debug=false;qml.debug=true;js.debug=true" plasmawindowed com.github.zakius.tiledstart > $HOME/applet.log 2>&1 &
sleep infinity
