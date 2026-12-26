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
hdiutil create -quiet -ov -volname Tuck -srcfolder "$contents" -format UDZO "$dmg"
hdiutil verify -quiet "$dmg"
echo "Built: $PWD/$dmg"
shasum -a 256 "$dmg"
