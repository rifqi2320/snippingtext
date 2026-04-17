#!/usr/bin/env bash
set -euo pipefail

APP_NAME="SnippingText"
BUNDLE_ID="com.rifqi.snippingtext"
MIN_MACOS="13.0"

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
  if git describe --tags --abbrev=0 >/dev/null 2>&1; then
    VERSION="$(git describe --tags --abbrev=0 | sed 's/^v//')"
  else
    VERSION="0.1.0"
  fi
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
BUILD_DIR="$ROOT_DIR/.build"
ARM_BIN="$DIST_DIR/${APP_NAME}-arm64"
X64_BIN="$DIST_DIR/${APP_NAME}-x86_64"
UNIVERSAL_BIN="$DIST_DIR/${APP_NAME}"
APP_DIR="$DIST_DIR/${APP_NAME}.app"
ZIP_PATH="$DIST_DIR/${APP_NAME}-macOS-universal.zip"

rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

swift build -c release --arch arm64
cp "$BUILD_DIR/arm64-apple-macosx/release/$APP_NAME" "$ARM_BIN"

swift build -c release --arch x86_64
cp "$BUILD_DIR/x86_64-apple-macosx/release/$APP_NAME" "$X64_BIN"

lipo -create "$ARM_BIN" "$X64_BIN" -output "$UNIVERSAL_BIN"
chmod +x "$UNIVERSAL_BIN"

mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$UNIVERSAL_BIN" "$APP_DIR/Contents/MacOS/$APP_NAME"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleVersion</key>
  <string>$VERSION</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_MACOS</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSMicrophoneUsageDescription</key>
  <string>Not used directly. Reserved for potential future speech features.</string>
  <key>NSScreenCaptureUsageDescription</key>
  <string>SnippingText needs screen capture access to capture selected text for OCR.</string>
</dict>
</plist>
PLIST

ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ZIP_PATH"

echo "Packaged: $ZIP_PATH"
