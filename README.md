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

    ./install.sh
    systemctl --user restart plasma-plasmashell

Then replace the Tiled Launcher icon on the panel with this widget. The old
widget stays installed and untouched until you decide to remove it.

## Tiles

- Tile coordinates from Tiled Launcher configs port 1:1: both engines use the
  same cell formula (`gridUnit * 2.5 * multiplier`) and the same JSON schema.
- External tiles are shared with the upstream widgets via
  `~/.local/share/tiledscreen/tiles/`. The calendar tile you use is vendored
  here under `extras/calendar-tile/` (owned copy); install it into the shared
  store with the widget's "Install from file" if it is ever missing.

## Upstream

`upstream-screen` and `upstream-launcher` remotes are kept for diffing and for
future PRs of generalizable fixes. Local-only changes stay local; the SPDX
headers keep upstream attribution (LGPL-2.1).
