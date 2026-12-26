#!/bin/zsh
# Builds .build/Tuck.app for Apple silicon and Intel Macs. Does not open, install or change anything else.
# The folder is hidden so that Spotlight does not list this copy next to the installed one.
set -e
cd "${0:A:h}/.."
# Each kind of Mac has its own build folder, so the two can be built at the same time.
builds=()
for arch in arm64 x86_64; do
  nice -n 15 swift build -c release --product Tuck --arch $arch --scratch-path .build/$arch &
  builds+=($!)
done
for build in $builds; do wait $build; done
app=".build/Tuck.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
lipo -create .build/{arm64,x86_64}/release/Tuck -output "$app/Contents/MacOS/Tuck"
mkdir -p "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp Resources/Info.plist "$app/Contents/Info.plist"
# Ad-hoc signature: enough for this Mac. On other Macs, macOS warns before opening a downloaded copy.
codesign --force --sign - --identifier io.github.maheenncodes.tuck "$app"
codesign --verify --strict "$app"
echo "Built: $PWD/$app"
