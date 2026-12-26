#!/bin/zsh
# Makes the picture and layout in Resources/Installer again. Opens nothing.
# Needs a Python with ds_store and mac_alias: python3 -m venv FOLDER && FOLDER/bin/pip install ds_store mac_alias
# Then run: PYTHON=FOLDER/bin/python3 design/installer/make.sh
set -e
here="${0:A:h}"; out="$here/../../Resources/Installer"; work=$(mktemp -d)
trap 'hdiutil detach -quiet "$work/mount" 2>/dev/null || true; rm -rf "$work"' EXIT
swiftc -parse-as-library "$here/background.swift" -o "$work/background"
"$work/background" "$work"
tiffutil -cathidpicheck "$work/background.png" "$work/background@2x.png" -out "$out/background.tiff"
# The layout points at the picture on a disk named Tuck, so it is made from one.
mkdir "$work/disk" "$work/mount"
cp "$out/background.tiff" "$work/disk/.background.tiff"
hdiutil create -quiet -volname Tuck -srcfolder "$work/disk" -fs HFS+ -format UDZO "$work/disk.dmg"
hdiutil attach -quiet -nobrowse -readonly -noautoopen -mountpoint "$work/mount" "$work/disk.dmg"
rm -f "$out/layout"
"${PYTHON:-python3}" "$here/layout.py" "$work/mount" "$out/layout"
echo "Made: $out"
