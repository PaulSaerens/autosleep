#!/usr/bin/env bash
# Builds AutoSleep.app into ./build. Pass --install to copy it to /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)/AutoSleep"

APP="build/AutoSleep.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/AutoSleep"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"

# Ad-hoc signature (needed on Apple Silicon and for Launch at login).
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x AutoSleep 2>/dev/null || true
  rm -rf /Applications/AutoSleep.app
  cp -R "$APP" /Applications/
  echo "Installed to /Applications/AutoSleep.app"
  open /Applications/AutoSleep.app
fi
