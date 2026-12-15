#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Riffnote"
APP_BUNDLE="$ROOT/.build/installer/$APP_NAME.app"
PKG_ROOT="$ROOT/.build/installer/pkgroot"
ICON_FILE="$ROOT/assets/AppIcon.icns"
OUTPUT="$ROOT/dist/$APP_NAME-Installer.pkg"
ARM_BUILD_PATH="$ROOT/.build/Arm64"
INTEL_BUILD_PATH="$ROOT/.build/x86_64"
ARM_PRODUCT="$ARM_BUILD_PATH/out/Products/Release/$APP_NAME"
INTEL_PRODUCT="$INTEL_BUILD_PATH/out/Products/Release/$APP_NAME"

cd "$ROOT"
swift build --configuration release --triple arm64-apple-macosx14.0 --build-path "$ARM_BUILD_PATH"
swift build --configuration release --triple x86_64-apple-macosx14.0 --build-path "$INTEL_BUILD_PATH"

rm -rf "$APP_BUNDLE" "$PKG_ROOT"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$PKG_ROOT" "$ROOT/dist"
lipo -create "$ARM_PRODUCT" "$INTEL_PRODUCT" -output "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ICON_FILE" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

cat > "$APP_BUNDLE/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key>
	<string>Riffnote</string>
	<key>CFBundleIdentifier</key>
	<string>com.riffnote.app</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>CFBundleName</key>
	<string>Riffnote</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>14.0</string>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_BUNDLE"
cp -R "$APP_BUNDLE" "$PKG_ROOT/"

rm -f "$OUTPUT"
pkgbuild --root "$PKG_ROOT" --identifier com.riffnote.installer \
  --version 1.0 --install-location /Applications "$OUTPUT"
echo "Installer creato: $OUTPUT"
