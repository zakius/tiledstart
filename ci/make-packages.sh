#!/usr/bin/env bash
# Build the three release assets from the same files. Needs nfpm, jq, git and zip.
set -euo pipefail

id=$(jq -er .KPlugin.Id package/metadata.json)
version=$(jq -r .KPlugin.Version package/metadata.json)
mkdir -p dist
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
config=$work/nfpm.yaml
# Use tracked files only so local caches and retired tiles never ship.
git ls-files -z package LICENSES | tar -cf - --null -T - | tar -xf - -C "$work"
mv "$work/LICENSES" "$work/package/"
archive=$PWD/dist/plasma-tiledstart.plasmoid
rm -f "$archive"
(cd "$work/package" && zip -9 -q -r -X -D "$archive" metadata.json contents LICENSES)
cat "$work"/package/LICENSES/{NOTICE,*.txt} > "$work/copyright"
cat > "$config" <<YAML
name: plasma-tiledstart
arch: all
platform: linux
version: $version
maintainer: zakius <2071503+zakius@users.noreply.github.com>
homepage: https://github.com/zakius/tiledstart
license: LGPL-2.1-or-later AND GPL-2.0-or-later AND LGPL-3.0-or-later AND LGPL-2.1-only
description: |-
  Full-screen, Windows 10 style start menu with tiles for Plasma 6.
contents:
  - src: $work/package/
    dst: /usr/share/plasma/plasmoids/$id
  - src: $work/copyright
    dst: /usr/share/doc/plasma-tiledstart/copyright
    packager: deb
  - src: $work/copyright
    dst: /usr/share/licenses/plasma-tiledstart/COPYING
    type: license
    packager: rpm
# xz sees that the license texts occur twice, gzip's window is too short to.
deb:
  compression: xz
rpm:
  compression: xz
overrides:
  deb:
    depends: ["plasma-workspace (>= 4:6.0)", python3]
  rpm:
    depends: ["plasma-workspace >= 6.0", python3]
YAML
# No version in the names, so releases/latest/download links keep working.
nfpm package --config "$config" --packager rpm --target dist/plasma-tiledstart.noarch.rpm
nfpm package --config "$config" --packager deb --target dist/plasma-tiledstart_all.deb

ls -l dist
