#!/usr/bin/env bash
# Builds AutoSleep.app into ./build.
#   --install   also copy it to /Applications and launch it
#   --release   universal binary (Apple Silicon + Intel) and build/AutoSleep-<version>.zip
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="${1:-}"
if [[ "$MODE" == "--release" ]]; then
  ARCHS=(--arch arm64 --arch x86_64)
else
  ARCHS=()
fi

swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/AutoSleep"

APP="build/AutoSleep.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/AutoSleep"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"

# Ad-hoc signature (needed on Apple Silicon and for Launch at login).
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "$MODE" == "--release" ]]; then
  VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
  ZIP="build/AutoSleep-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  lipo -archs "$APP/Contents/MacOS/AutoSleep"
  echo "Packaged $ZIP"
fi

if [[ "$MODE" == "--install" ]]; then
  pkill -x AutoSleep 2>/dev/null || true
  rm -rf /Applications/AutoSleep.app
  cp -R "$APP" /Applications/
  echo "Installed to /Applications/AutoSleep.app"
  open /Applications/AutoSleep.app
fi
