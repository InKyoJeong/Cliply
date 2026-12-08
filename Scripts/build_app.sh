#!/bin/bash
# Builds Cliply.app (release) into ./build, ready to run or drag to /Applications.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# Make the icon if it is missing.
if [[ ! -f "$ROOT/Resources/AppIcon.icns" ]]; then
    bash "$ROOT/Scripts/make_icon.sh"
fi

echo "Building release binary…"
swift build -c release
BIN="$(swift build -c release --show-bin-path)/Cliply"

APP="$ROOT/build/Cliply.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/Cliply"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

# Sign with a stable identity so the Accessibility permission (needed for
# auto-paste) survives rebuilds. Ad-hoc signatures change every build, which
# makes macOS forget the permission. Override with CLIPLY_SIGN_IDENTITY.
IDENTITY="${CLIPLY_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development: .*/ {print $2}' | while read -r id; do security find-certificate -c "$id" -p | openssl x509 -noout -subject | grep -q 'OU=ZK9Y296K5C' && echo "$id" && break; done)}"
if [[ -n "$IDENTITY" ]]; then
    codesign --force --deep --sign "$IDENTITY" "$APP"
    echo "Signed with: $IDENTITY"
else
    codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
    echo "Signed ad-hoc (Accessibility permission resets on each rebuild)"
fi

echo "Built $APP"
echo "Run it with:  open \"$APP\""
echo "Install it with:  cp -R \"$APP\" /Applications/"
