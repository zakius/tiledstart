# tiledstart

- Work happens in `package/` (the widget). `ci/` builds the packages. See README.md for what this widget is built from.
- `upstream/` holds untracked checkouts of the two upstream widgets, for reading and diffing only. Their author wants no AI contributions: their `CLAUDE.md` files state it. Never send AI-made changes upstream (no PRs, issues or patches); the README's "future PRs" are for zakius to make by hand.
- During development zakius tests on the vivobook: deploy every change with `./install.sh vivobook`, not through repo.zakius.xyz. Push, merge, tag or release only when zakius asks.
- `dev/harness/` runs the widget in a container on a virtual display: reproduce and check UI bugs there before deploying.
