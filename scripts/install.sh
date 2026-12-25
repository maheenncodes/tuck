#!/bin/zsh
# Builds Tuck, puts it in Applications and opens it. Closes Tuck first if it is open.
set -e
cd "${0:A:h}/.."
echo "Building Tuck. The first time can take a few minutes."
./scripts/build-app.sh
new=.build/Tuck.app
installed=/Applications/Tuck.app

signature() { codesign -dvvv "$1" 2>&1 | grep '^CDHash=' || true }
before=$(signature "$installed")

pkill -x Tuck && sleep 1 || true
rm -rf "$installed"
ditto "$new" "$installed"

# macOS ties the permission for one-step pasting to one exact build. Clearing the old entry
# avoids a switch that looks on but does nothing. On a first install there is nothing to clear.
if [[ -n $before && $(signature "$installed") != "$before" ]]; then
  tccutil reset Accessibility io.github.maheenncodes.tuck >/dev/null 2>&1 || true
  echo "If you use one-step pasting, turn it on again in Tuck's Settings."
fi
open "$installed"
echo "Installed: $installed"
