#!/bin/bash
# Install/update the fork into the user plasmoids directory.
# Takes effect the next time plasmashell starts.
set -e
dest="$HOME/.local/share/plasma/plasmoids/com.github.zakius.tiledstart"
rsync -a --delete --exclude '.git' package/ "$dest/"
echo "Installed to $dest"
echo "Load it: systemctl --user restart plasma-plasmashell"
