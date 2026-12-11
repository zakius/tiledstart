#!/usr/bin/env bash
# Builds the noarch .rpm and .deb of the widget into dist/. Needs nfpm and jq.
set -euo pipefail

id=com.github.zakius.tiledstart
version=$(jq -r .KPlugin.Version package/metadata.json)
mkdir -p dist
config=$(mktemp)
cat > "$config" <<YAML
name: plasma-tiledstart
arch: all
platform: linux
version: $version
maintainer: zakius <2071503+zakius@users.noreply.github.com>
homepage: https://github.com/zakius/tiledstart
license: LGPL-2.1-or-later
description: |-
  Full-screen, Windows 10 style start menu with tiles for Plasma 6.
contents:
  - src: package/
    dst: /usr/share/plasma/plasmoids/$id
  - src: LICENSES/LGPL-2.1-or-later.txt
    dst: /usr/share/doc/plasma-tiledstart/copyright
    packager: deb
  - src: LICENSES/LGPL-2.1-or-later.txt
    dst: /usr/share/licenses/plasma-tiledstart/LGPL-2.1-or-later.txt
    type: license
    packager: rpm
overrides:
  deb:
    depends: [plasma-workspace, python3]
  rpm:
    depends: [plasma-workspace, python3]
YAML
# No version in the names, so releases/latest/download links keep working.
nfpm package --config "$config" --packager rpm --target dist/plasma-tiledstart.noarch.rpm
nfpm package --config "$config" --packager deb --target dist/plasma-tiledstart_all.deb
rm -f "$config"
ls -l dist
