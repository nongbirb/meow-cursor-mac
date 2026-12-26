#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP="$DIST/MeowCursor.app"
VERSION="${VERSION:-2.2.0}"
UNIVERSAL="${UNIVERSAL:-0}"

rm -rf "$DIST"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

if [[ "$UNIVERSAL" == "1" ]]; then
  echo "Building universal binary (arm64 + x86_64)..."
  swift build -c release --arch arm64 --arch x86_64 --package-path "$ROOT"
  BIN="$ROOT/.build/apple/Products/Release/MeowCursor"
  BUNDLE_SRC="$ROOT/.build/apple/Products/Release/MeowCursor_MeowCursorCore.bundle"
else
  echo "Building native release binary..."
  swift build -c release --package-path "$ROOT"
  BIN_DIR="$(swift build -c release --show-bin-path --package-path "$ROOT")"
  BIN="$BIN_DIR/MeowCursor"
  BUNDLE_SRC="$BIN_DIR/MeowCursor_MeowCursorCore.bundle"
fi

cp "$BIN" "$APP/Contents/MacOS/MeowCursor"
chmod +x "$APP/Contents/MacOS/MeowCursor"

# Copy resource assets directly into Contents/Resources so Bundle.main finds them cleanly
cp "$ROOT/Sources/MeowCursorCore/Resources/"* "$APP/Contents/Resources/"
if [[ -d "$BUNDLE_SRC" ]]; then
  cp -R "$BUNDLE_SRC" "$APP/Contents/Resources/"
fi

# Generate macOS .icns from AppIcon.png
ICONSET="$DIST/AppIcon.iconset"
SRC_ICON="$ROOT/Sources/MeowCursorCore/Resources/AppIcon.png"
if [[ -f "$SRC_ICON" ]] && command -v sips >/dev/null && command -v iconutil >/dev/null; then
  mkdir -p "$ICONSET"
  for sz in 16 32 64 128 256 512; do
    sips -z $sz $sz "$SRC_ICON" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z $sz2 $sz2 "$SRC_ICON" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$ICONSET"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>MeowCursor</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.meowcursor.mac</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Meow Cursor</string>
    <key>CFBundleDisplayName</key>
    <string>Meow Cursor</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>MIT License</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" || true

# Package ZIP
(cd "$DIST" && zip -r -q "MeowCursor-macOS.zip" "MeowCursor.app")

# Package DMG
if command -v hdiutil >/dev/null; then
  DMG_STAGE="$DIST/dmg_stage"
  mkdir -p "$DMG_STAGE"
  cp -R "$APP" "$DMG_STAGE/"
  ln -s /Applications "$DMG_STAGE/Applications"
  hdiutil create -volname "Meow Cursor" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DIST/MeowCursor-macOS.dmg" >/dev/null
  rm -rf "$DMG_STAGE"
fi

ls -lh "$DIST"
