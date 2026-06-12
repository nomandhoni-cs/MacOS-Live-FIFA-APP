#!/bin/bash
set -e

APP_NAME="BTV HD Live"
VOLUME_NAME="$APP_NAME"
MOUNT_DIR="/Volumes/${VOLUME_NAME}"

if [ ! -d "$MOUNT_DIR" ]; then
  echo "❌ DMG not mounted. Mount it first, then run this script."
  exit 1
fi

echo "🎨 Configuring DMG window layout..."

osascript <<APPLESCRIPT
tell application "Finder"
    tell disk "${VOLUME_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {100, 100, 760, 500}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 90
        set background picture of viewOptions to file ".background.png"
        set position of item "${APP_NAME}.app" of container window to {180, 170}
        set position of item "Applications" of container window to {480, 170}
        close
        open
        update without registering applications
        delay 2
        close
    end tell
end tell
APPLESCRIPT

echo "✅ Layout configured. Eject and re-open the DMG to see changes."
