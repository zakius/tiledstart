#!/bin/bash
# Copies the widget into the user plasmoids folder and restarts plasmashell.
# With a host argument (./install.sh vivobook) it does that over ssh.
set -e
cd "$(dirname "$0")"
dir=.local/share/plasma/plasmoids/com.github.zakius.tiledstart
if [ -n "$1" ]; then
    ssh "$1" "mkdir -p ~/$dir"
    rsync -a --delete package/ "$1:$dir/"
    ssh "$1" systemctl --user restart plasma-plasmashell
else
    mkdir -p ~/$dir
    rsync -a --delete package/ ~/$dir/
    systemctl --user restart plasma-plasmashell
fi
echo "Installed and reloaded${1:+ on $1}"
