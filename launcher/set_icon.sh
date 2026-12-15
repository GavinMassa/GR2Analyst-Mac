#!/bin/zsh
# Gives GR2Analyst3.app GR2Analyst's own icon, centered on the radome.
# Usage: set_icon.sh path/to/gr2analyst.exe path/to/GR2Analyst3.app
# Prints "changed" if the app's icon was updated.

set -euo pipefail
EXE="$1" APP="$2"
HERE="${0:A:h}"
command -v python3 >/dev/null 2>&1 && python3 -c '' 2>/dev/null || exit 1
[[ -f "$EXE" && -d "$APP" ]] || exit 1

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 -I "$HERE/exe_icon.py" "$EXE" "$tmp/gr2.ico" 2>/dev/null
sips -s format png "$tmp/gr2.ico" --out "$tmp/gr2.png" >/dev/null 2>&1
# The 256px icon has the radome left of center (measured center x=117):
# crop a square around it, then scale up for the Dock.
if [[ "$(sips -g pixelWidth "$tmp/gr2.png" | awk '/pixelWidth/{print $2}')" == 256 ]]; then
  sips -c 234 234 --cropOffset 12 0 "$tmp/gr2.png" >/dev/null 2>&1
fi
sips -z 512 512 "$tmp/gr2.png" >/dev/null 2>&1
sips -s format icns "$tmp/gr2.png" --out "$tmp/gr2.icns" >/dev/null 2>&1

R="$APP/Contents/Resources"
if cmp -s "$tmp/gr2.icns" "$R/applet.icns" \
   && ! plutil -extract CFBundleIconName raw "$APP/Contents/Info.plist" >/dev/null 2>&1; then
  exit 0
fi
cp "$tmp/gr2.icns" "$R/applet.icns"
# Newer macOS prefers the default script icon in Assets.car over applet.icns.
plutil -remove CFBundleIconName "$APP/Contents/Info.plist" 2>/dev/null || true
rm -f "$R/Assets.car"
xattr -cr "$APP"
codesign --force -s - "$APP" >/dev/null 2>&1 || true
touch "$APP"
echo changed
