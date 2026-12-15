#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
./check.sh
./build.sh
stage="$(mktemp -d "$PWD/build/dmg.XXXXXX")"
image="$PWD/build/Stay-Awake-Timer-macOS.dmg"
ditto --noextattr "build/Stay Awake Timer.app" "$stage/Stay Awake Timer.app"
ln -s /Applications "$stage/Applications"
codesign --verify --deep --strict "$stage/Stay Awake Timer.app"
hdiutil create -quiet -ov -volname "Stay Awake Timer" -fs APFS -format UDZO \
    -srcfolder "$stage" "$image"
hdiutil verify "$image"
(cd build && shasum -a 256 Stay-Awake-Timer-macOS.dmg)
