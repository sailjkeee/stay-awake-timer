#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p build/module-cache
/usr/bin/xcrun swiftc -swift-version 5 -parse-as-library -warnings-as-errors \
    -module-cache-path "$PWD/build/module-cache" Sources/AwakeTimer.swift Tests/CheckAwakeTimer.swift \
    -framework IOKit -o build/CheckAwakeTimer
build/CheckAwakeTimer
/usr/bin/plutil -lint Resources/Info.plist Resources/ru.lproj/InfoPlist.strings
