# Tiled Start

A full-screen Plasma 6 launcher with tiles, keyboard navigation and fuzzy
search. Tiled Start is an independent fork of Kavinu Nethsara’s
[Tiled Screen 2.3](https://github.com/kavinunethsara/tiledscreen/tree/b46f11e)
with work from [Tiled Launcher](https://github.com/kavinunethsara/tiledlauncher).
Development included substantial AI assistance. See the [credits and licenses](LICENSES/NOTICE).

Plugin ID `com.github.zakius.tiledstart`.

## Install

Choose one method. A per-user copy takes precedence over a system package.

- **Plasma 6 with Python 3** — download [plasma-tiledstart.plasmoid](https://github.com/zakius/tiledstart/releases/latest/download/plasma-tiledstart.plasmoid).
  In Add Widgets, choose **Get New Widgets → Install Widget From Local File**.
  For a manual update, download the new file and run
  `kpackagetool6 -t Plasma/Applet -u ./plasma-tiledstart.plasmoid`.
- **Fedora** — enable [the DNF repository](https://repo.zakius.xyz/), then run
  `sudo dnf install plasma-tiledstart`.
- **Debian or Ubuntu with Plasma 6** — enable [the APT repository](https://repo.zakius.xyz/),
  then run `sudo apt update && sudo apt install plasma-tiledstart`.

The repositories deliver updates through DNF or APT. Standalone
[RPM](https://github.com/zakius/tiledstart/releases/latest/download/plasma-tiledstart.noarch.rpm)
and [DEB](https://github.com/zakius/tiledstart/releases/latest/download/plasma-tiledstart_all.deb)
downloads are also available. Log out and back in if needed, then add
**Tiled Start** to your panel.

## Search and navigation

- Start typing to search. Escape clears a query, then closes Start on the next press.
- All apps and search cover the left side of the grid. Tiles underneath
  disappear temporarily so the remaining tiles stay in place.
- An arrow key enters the grid. Use the arrow keys to move between tiles
  or press Left from the leftmost tile to return to the open list.

## Tiles

Right-click empty space and choose **Add Tile**. Choose **Clock** to show local
time. Right-click a clock and choose **Edit Tile** to change its size, time
format, seconds, date or background. Each clock has its own settings.

**Delete Tile** offers **Undo** for six seconds. Undo restores the tile
in its original position if the space is still free.

- Tile coordinates from Tiled Launcher configs port 1:1: both engines use the
  same cell formula (`gridUnit * 2.5 * multiplier`) and the same JSON schema.
- The calendar tile is bundled as a builtin tile (`Tile/builtin/calendar`), with
  its upstream plugin id. External tiles still load from the store shared with
  the upstream widgets, `~/.local/share/tiledscreen/tiles/`; a tile there with
  the same plugin id as a builtin one is skipped.

## Development and releases

Run `./install.sh` locally or `./install.sh vivobook` over SSH to copy the
development widget and restart Plasma Shell on the target machine.

Run `ci/make-packages.sh` with Git, jq, tar, zip and nFPM installed.
`ci/check-packages.sh` checks the payloads using unzip, dpkg-deb, rpm2cpio
and cpio. PRs and manual workflow runs build and test without publishing.
Push a tag matching `v<version>` from `package/metadata.json` to publish all
three assets. [The repository publisher](https://github.com/zakius/repo)
indexes RPM and DEB on its six-hour schedule or on a release dispatch
when `REPO_DISPATCH_TOKEN` is configured.
