#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP=build/Clacksy.app
IDENTITY="${CLACKSY_IDENTITY:-Clacksy Dev}"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/* "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/"
swiftc -O -swift-version 5 -target arm64-apple-macos26.0 Sources/*.swift -o "$APP/Contents/MacOS/Clacksy"

if security find-identity -p codesigning | grep -qF -- "$IDENTITY"; then
    codesign --force --sign "$IDENTITY" "$APP"
else
    echo "Warning: certificate '$IDENTITY' not found. Permission will reset after each rebuild."
    codesign --force --sign - "$APP"
fi

echo "Built $APP"
du -sh "$APP"

if [ "${1:-}" = "install" ]; then
    pkill -x Clacksy || true
    rm -rf /Applications/Clacksy.app
    ditto "$APP" /Applications/Clacksy.app
    echo "Installed to /Applications/Clacksy.app"
fi
