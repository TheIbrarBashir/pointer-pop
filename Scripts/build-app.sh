#!/bin/bash
# Builds "Pointer Pop.app" into ./build. Usage: Scripts/build-app.sh [--run]
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Pointer Pop.app"

swift build -c release --product PointerPop
BIN="$(swift build -c release --product PointerPop --show-bin-path)/PointerPop"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/PointerPop"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Ad-hoc signature: enough to run on this Mac.
codesign --force --sign - "$APP"

echo "Built: $APP"
if [[ "${1:-}" == "--run" ]]; then open "$APP"; fi
