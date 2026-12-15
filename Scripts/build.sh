#!/bin/bash
# Builds Jack.app and Jack-<version>.dmg into ./build. Needs only the Xcode command line tools.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.1.0}"
BUILD="${BUILD_NUMBER:-1}"
APP="build/Jack.app"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# One binary that runs on both Apple Silicon and Intel Macs.
swift build -c release --arch arm64
swift build -c release --arch x86_64
lipo -create \
    .build/arm64-apple-macosx/release/Jack \
    .build/x86_64-apple-macosx/release/Jack \
    -output "$APP/Contents/MacOS/Jack"

sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Packaging/Info.plist > "$APP/Contents/Info.plist"

ICONSET="build/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    double=$((size * 2))
    sips -z "$size" "$size" Packaging/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z "$double" "$double" Packaging/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Signed without a developer identity, so macOS asks before the first launch.
codesign --force --deep --sign - "$APP"
codesign --verify --strict "$APP"

STAGE="build/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Jack" -srcfolder "$STAGE" -ov -format UDZO "build/Jack-$VERSION.dmg" >/dev/null
rm -rf "$STAGE" "$ICONSET"

echo "Built $APP and build/Jack-$VERSION.dmg"
