#!/bin/zsh
# Builds Tuck, puts it in Applications and opens it. Closes Tuck first if it is open.
set -e
cd "${0:A:h}/.."
echo "Building Tuck. The first time takes about a minute."
./scripts/build-app.sh
new=.build/Tuck.app
installed=/Applications/Tuck.app

signature() { codesign -dvvv "$1" 2>&1 | grep '^CDHash=' || true }
before=$(signature "$installed")

pkill -x Tuck && sleep 1 || true
rm -rf "$installed"
ditto "$new" "$installed"

# macOS ties the Accessibility permission to one exact build. Clearing the old entry
# avoids a switch that looks on but does nothing.
if [[ $(signature "$installed") != "$before" ]]; then
  tccutil reset Accessibility io.github.maheenncodes.tuck
  echo "Turn on one-step pasting again in Tuck's Settings."
fi
open "$installed"
echo "Installed: $installed"
