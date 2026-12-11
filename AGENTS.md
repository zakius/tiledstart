# tiledstart

- Work happens in `package/` (the widget). `ci/` builds the packages. See README.md for what this widget is built from.
- `upstream/` holds untracked checkouts of the two upstream widgets, for reading and diffing only. Their author wants no AI contributions: their `CLAUDE.md` files state it. Never send AI-made changes upstream (no PRs, issues or patches); the README's "future PRs" are for zakius to make by hand.
- During development zakius tests on the vivobook: deploy every change with `./install.sh vivobook`, not through repo.zakius.xyz. Push, merge, tag or release only when zakius asks.
- `dev/harness/` runs the widget in a container on a virtual display: reproduce and check UI bugs there before deploying.
- Speed target: every visual response (opening the menu, a keystroke in search, a focus move) lands within one frame, 16 ms at 60 Hz, measured on the vivobook. Timing probes and the uinput driver live in `~/.cache/tiledstart-harness/` (`mkperf.py`, `viv-run2.sh`, `drive.py`).
- main (zakius's desktop, 50 Hz 4K) also runs tiledstart in its panel; `./install.sh` with no host updates it. Measure there with `~/.cache/tiledstart-main/` (`run.sh` drives a plasmawindowed copy, `parse.py` reads the timings, `memab.sh` measures memory), which needs main unlocked and pops the menu on its screen.
- What made the first open slow, so keep it out of the menu: `Kirigami.Icon` given a name (it searches the icon theme on disk during layout; use `AppIcon` with a file from the search index), Plasma controls drawn from SVG theme frames (`ToolButton`, `ScrollView`'s scroll bars, Kirigami's `Avatar`), `layer.enabled` and hidden effects, and per-cell or per-day delegates (the tile grid and the calendar draw from arithmetic).
