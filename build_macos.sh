#!/bin/sh
set -eu
cd "$(dirname "$0")"
output=build/v0.3
app="$output/Pamir.app"
mkdir -p "$output"
touch build/.gdignore
godot="${GODOT:-godot}"
"$godot" --headless --import
"$godot" --headless --export-release macOS "$app"
binary="$app/Contents/MacOS/Mountain Survival - Lost in Pamir"
test -f "$binary"
if [ "$(lipo -archs "$binary")" != "arm64" ]; then
    lipo "$binary" -thin arm64 -output "$binary.arm"
    mv "$binary.arm" "$binary"
fi
test "$(lipo -archs "$binary")" = "arm64"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
file "$binary"
plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
ditto -c -k --keepParent "$app" "$output/Pamir-arm64.zip"
unzip -tq "$output/Pamir-arm64.zip"
