#!/bin/zsh
# Runs the automated tests. Works with the command line tools alone: they include
# Apple's Testing framework, but Swift Package Manager needs to be told where it is.
# Shows nothing on screen. The one test that uses the real login Keychain is off unless TUCK_KEYCHAIN_TEST=1.
set -e
cd "${0:A:h}/.."
flags=()
dev=$(xcode-select -p)
if [[ $dev == *CommandLineTools* ]]; then
  fw=$dev/Library/Developer/Frameworks
  lib=$dev/Library/Developer/usr/lib
  flags=(-Xswiftc -F -Xswiftc $fw -Xlinker -F -Xlinker $fw -Xlinker -rpath -Xlinker $fw -Xlinker -rpath -Xlinker $lib)
fi
exec nice -n 15 swift test --scratch-path .build/tests $flags "$@"
