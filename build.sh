#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"
build_dir="$PWD/build"
application="$build_dir/Stay Awake Timer.app"
sdk="$(/usr/bin/xcrun --sdk macosx --show-sdk-path)"

mkdir -p "$build_dir/module-cache" "$application/Contents/MacOS" "$application/Contents/Resources"
for arch in arm64 x86_64; do
    /usr/bin/xcrun swiftc -sdk "$sdk" -target "$arch-apple-macos14.0" -swift-version 5 \
        -parse-as-library -O -warnings-as-errors -module-cache-path "$build_dir/module-cache" \
        Sources/*.swift -framework IOKit -o "$build_dir/StayAwakeTimer-$arch"
done
/usr/bin/xcrun lipo -create "$build_dir/StayAwakeTimer-arm64" "$build_dir/StayAwakeTimer-x86_64" \
    -output "$application/Contents/MacOS/StayAwakeTimer"

iconset="$build_dir/AppIcon.iconset"
mkdir -p "$iconset"
for size in 16 32 128 256 512; do
    /usr/bin/sips -z "$size" "$size" Resources/AppIcon.png \
        --out "$iconset/icon_${size}x${size}.png" >/dev/null
    /usr/bin/sips -z "$((size*2))" "$((size*2))" Resources/AppIcon.png \
        --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "$iconset" -o "$application/Contents/Resources/AppIcon.icns"
/usr/bin/install -m 644 Resources/Info.plist "$application/Contents/Info.plist"
/usr/bin/ditto Resources/ru.lproj "$application/Contents/Resources/ru.lproj"
/usr/bin/codesign --force --sign - --timestamp=none "$application"
/usr/bin/codesign --verify --strict "$application"
printf '%s\n' "$application"
