#!/bin/sh
set -eu
mkdir -p build/v0.2
"${GODOT:-godot}" --headless --export-release macOS build/v0.2/Pamir.app
app=build/v0.2/Pamir.app
binary="$app/Contents/MacOS/Mountain Survival - Lost in Pamir"
lipo "$binary" -thin arm64 -output "$binary.arm"
mv "$binary.arm" "$binary"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
file "$binary"
