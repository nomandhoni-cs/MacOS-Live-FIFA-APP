#!/bin/bash
set -e

PROJECT="BTV HD Live.xcodeproj"
SCHEME="BTV HD Live"
APP_NAME="BTV HD Live"
BUILD_DIR="build"
DMG_NAME="${APP_NAME}.dmg"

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
echo "📦 Creating DMG..."

rm -f "$BUILD_DIR/$DMG_NAME"

hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$APP_PATH" \
  -ov \
  -format UDZO \
  "$BUILD_DIR/$DMG_NAME"

echo "✅ DMG created: $BUILD_DIR/$DMG_NAME"
ls -lh "$BUILD_DIR/$DMG_NAME"
