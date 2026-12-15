#!/bin/zsh
# Gives GR2Analyst3.app its icon (a photo of the KMUX radar, launcher/GR2Analyst.icns).
# Usage: set_icon.sh path/to/GR2Analyst3.app
# Prints "changed" if the app's icon was updated.

set -euo pipefail
APP="$1"
ICON="${0:A:h}/GR2Analyst.icns"
R="$APP/Contents/Resources"
[[ -d "$R" && -f "$ICON" ]] || exit 1

if cmp -s "$ICON" "$R/applet.icns" \
   && ! plutil -extract CFBundleIconName raw "$APP/Contents/Info.plist" >/dev/null 2>&1; then
  exit 0
fi
cp "$ICON" "$R/applet.icns"
# Newer macOS prefers the default script icon in Assets.car over applet.icns.
plutil -remove CFBundleIconName "$APP/Contents/Info.plist" 2>/dev/null || true
rm -f "$R/Assets.car"
xattr -cr "$APP"
codesign --force -s - "$APP" >/dev/null 2>&1 || true
touch "$APP"
echo changed
