#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(mktemp -d "${TMPDIR:-/tmp}/pomodoro-build.XXXXXX")
trap 'rm -rf "$stage"' EXIT
name=Pomodoro-overlay
bundle="$stage/$name.app"
binary="$bundle/Contents/MacOS/PomodoroOverlay"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources" build
cp Info.plist "$bundle/Contents/"
cp Resources/Chime.wav Resources/AppIcon.icns Resources/DailyQuotes.json "$bundle/Contents/Resources/"
architectures=(arm64 x86_64)
for arch in "${architectures[@]}"; do
    swiftc -swift-version 6 -O -target "$arch-apple-macos13.0" \
        -module-cache-path "${TMPDIR:-/tmp}/pomodoro-modules" Sources/*.swift -o "$stage/$arch"
done
lipo -create "$stage/arm64" "$stage/x86_64" -output "$binary"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)
archive="$name-v$version-macOS-universal.zip"
ditto -c -k --keepParent --norsrc "$bundle" "$stage/$archive"
ditto --norsrc "$bundle" "build/$name.app"
cp "$stage/$archive" build/
(cd build && shasum -a 256 "$archive" > "$archive.sha256")
