#!/bin/bash
set -e

PROJECT="BTV HD Live.xcodeproj"
SCHEME="BTV HD Live"
APP_NAME="BTV HD Live"
BUILD_DIR="build"
DMG_NAME="${APP_NAME}.dmg"
DMG_TEMP="${BUILD_DIR}/dmg-staging"
ASSETS_DIR="$BUILD_DIR/assets"
VOLUME_NAME="$APP_NAME"

echo "🎨 Generating assets with Bun + Sharp..."
bun run generate-assets.ts

echo ""
echo "🔨 Building ${APP_NAME} (Release)..."
xcodebuild -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  clean build 2>&1 | tail -1

APP_PATH="$BUILD_DIR/DerivedData/Build/Products/Release/${APP_NAME}.app"

if [ ! -d "$APP_PATH" ]; then
  echo "❌ Build failed — .app not found at $APP_PATH"
  exit 1
fi

echo "✅ Build succeeded"
echo "📦 Preparing DMG contents..."

rm -rf "$DMG_TEMP"
rm -f "$BUILD_DIR/$DMG_NAME"
mkdir -p "$DMG_TEMP"

cp -R "$APP_PATH" "$DMG_TEMP/"
ln -s /Applications "$DMG_TEMP/Applications"

if [ -f "$ASSETS_DIR/dmg-background.png" ]; then
  cp "$ASSETS_DIR/dmg-background.png" "$DMG_TEMP/.background.png"
fi

echo "💿 Creating DMG..."
hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$DMG_TEMP" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$BUILD_DIR/$DMG_NAME"

rm -rf "$DMG_TEMP"
rm -rf "$ASSETS_DIR"

echo ""
echo "✅ DMG created: $BUILD_DIR/$DMG_NAME"
ls -lh "$BUILD_DIR/$DMG_NAME"
echo ""
echo "📌 To set background + layout, open the DMG and run:"
echo "   bash configure-dmg-layout.sh"
