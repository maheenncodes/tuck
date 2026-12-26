#!/bin/zsh
# Builds .build/Tuck.dmg, the download for a GitHub release. Does not open, install or upload anything.
set -e
cd "${0:A:h}/.."
./scripts/build-app.sh
dmg=.build/Tuck.dmg
contents=$(mktemp -d)
chmod 755 "$contents"
trap 'rm -rf "$contents"' EXIT
ditto .build/Tuck.app "$contents/Tuck.app"
ln -s /Applications "$contents/Applications"
# The picture behind the icons, and the saved size and places that Finder uses to show the window.
cp Resources/Installer/background.tiff "$contents/.background.tiff"
cp Resources/Installer/layout "$contents/.DS_Store"
hdiutil create -quiet -ov -volname Tuck -srcfolder "$contents" -fs HFS+ -format UDZO "$dmg"
hdiutil verify -quiet "$dmg"
echo "Built: $PWD/$dmg"
shasum -a 256 "$dmg"
