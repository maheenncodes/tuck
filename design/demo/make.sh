#!/bin/zsh
# Draws docs/demo.gif again from the committed code. Works in a temporary copy, and opens nothing.
# Needs ffmpeg.
set -e
here="${0:A:h}"; app="$here/../.."; copy="${1:-$(mktemp -d)/tuck}"
[[ -d "$copy" ]] || git clone -q "$app" "$copy"
cp "$here/Demo.swift" "$copy/Sources/TuckApp/Pictures/"
print 'import Foundation\nimport TuckApp\ntry Demo.save(to: URL(fileURLWithPath: CommandLine.arguments[1]))' > "$copy/Sources/Pictures/main.swift"
cd "$copy"
swift build --product Pictures
rm -rf out && .build/debug/Pictures out
ffmpeg -v error -y -f concat -i out/frames.txt -fps_mode passthrough \
  -vf "split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" \
  -loop 0 "$app/docs/demo.gif"
