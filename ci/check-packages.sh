#!/usr/bin/env bash
# Compare the installed widget trees, including Python helpers and licenses.
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
widget=usr/share/plasma/plasmoids/$(jq -er .KPlugin.Id package/metadata.json)
unzip -q dist/plasma-tiledstart.plasmoid -d "$work/widget"
git ls-files -z package | while IFS= read -r -d '' file; do
    cmp "$file" "$work/widget/${file#package/}"
done
diff -r LICENSES "$work/widget/LICENSES"
dpkg-deb -x dist/plasma-tiledstart_all.deb "$work/deb"
mkdir "$work/rpm"
rpm2cpio dist/plasma-tiledstart.noarch.rpm | (cd "$work/rpm" && cpio -idm --quiet)
for format in deb rpm; do
    diff -r "$work/widget" "$work/$format/$widget"
done
