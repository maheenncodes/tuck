#!/bin/zsh
# Builds .build/Tuck.app. Does not open, install or change anything else.
# The folder is hidden so that Spotlight does not list this copy next to the installed one.
set -e
cd "${0:A:h}/.."
nice -n 15 swift build -c release --product Tuck
app=".build/Tuck.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Tuck" "$app/Contents/MacOS/Tuck"
mkdir -p "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp Resources/Info.plist "$app/Contents/Info.plist"
# Ad-hoc signature: enough for this Mac, not for sharing.
codesign --force --sign - --identifier io.github.maheenncodes.tuck "$app"
codesign --verify --strict "$app"
echo "Built: $PWD/$app"
