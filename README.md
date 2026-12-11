# Tiled Start

Full-screen start menu for Plasma 6, mashup of two upstream widgets by
Kavinu Nethsara:

- **Base:** [Tiled Screen](https://github.com/kavinunethsara/tiledscreen) 2.3
  (upstream `main`, commit `b46f11e`) — newer tile engine with the integrated
  editor, `Kicker.WindowSystem` focus handling, Plasma 6.8 launch fixes.
- **To port from [Tiled Launcher](https://github.com/kavinunethsara/tiledlauncher)**
  (zakius fork, installed at
  `~/.local/share/plasma/plasmoids/com.github.kavinunethsara.tiledlauncher`):
  the five keyboard-navigation commits (`0ecc740`..`6c692df`), adapted to this
  tile engine.

Plugin id: `com.github.zakius.tiledstart`.

## Keyboard behaviour to port

What the Tiled Launcher patches do, and this widget should too:

- The menu opens with the tiles focused but no cursor shown, and the app list hidden.
- Any letter shows the app list and types into the search.
- The first arrow puts the cursor on the top-left tile.
- Arrow presses on a focused tile never reach `Grid.qml`, because its `ScrollView` eats them: handle them in
  `Tile.qml`.

A reinstall of Tiled Launcher wipes the git repo inside its installed folder. The patches are backed up as
`git format-patch` files in `~/dev/tiledlauncher-patches` (apply with `git am`), except the installed repo's later
WIP commit `14864bb`.

Open: libplasma caps an AppletPopup at 95% of the screen (`appletpopup.cpp`). A `PlasmaCore.Dialog` instead would
clamp to the available geometry; whether the menu should fill the screen or keep a fixed size is undecided.

## Install

From repo.zakius.xyz: `sudo dnf install plasma-tiledstart`, then log in again and
add "Tiled Start" to the panel.

Tagging `v<version>` (the version in `package/metadata.json`) builds the .rpm and
.deb with `ci/make-packages.sh` and publishes a GitHub release, which the repo picks up.

During development, copy the widget straight over and restart plasmashell:

    ./install.sh            # this machine
    ./install.sh vivobook   # over ssh

## Tiles

- Tile coordinates from Tiled Launcher configs port 1:1: both engines use the
  same cell formula (`gridUnit * 2.5 * multiplier`) and the same JSON schema.
- The calendar tile is bundled as a builtin tile (`Tile/builtin/calendar`), with
  its upstream plugin id. External tiles still load from the store shared with
  the upstream widgets, `~/.local/share/tiledscreen/tiles/`; a tile there with
  the same plugin id as a builtin one is skipped.

## Upstream

`upstream-screen` and `upstream-launcher` remotes are kept for diffing and for
future PRs of generalizable fixes. Local-only changes stay local; the SPDX
headers keep upstream attribution (LGPL-2.1).
