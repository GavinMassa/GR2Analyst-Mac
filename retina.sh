#!/bin/zsh
# Turns Retina mode on or off. On: GR2Analyst draws at your screen's full
# resolution with 2x scaling, so lines and text are sharper. Off: standard
# resolution, scaled up by macOS (softer, but try it if something looks wrong).
#
# Usage (with GR2Analyst closed):  zsh GR2Analyst-Mac/retina.sh on|off

set -euo pipefail

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

REPO="${0:A:h}"
DEST="${REPO:h}"
BUNDLE="$DEST/engine/wswine.bundle"
export WINEPREFIX="$DEST/prefix" WINEDEBUG=-all

case "${1:-}" in
  on)  mode=y; dpi=192 ;;
  off) mode=n; dpi=96 ;;
  *)   die "say on or off, for example:  zsh ${REPO:t}/retina.sh off" ;;
esac
[[ -d "$BUNDLE" && -d "$WINEPREFIX" ]] || die "no GR2Analyst install found in $DEST"
if pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit), then run this again."
fi

W="$BUNDLE/bin/wine"
"$W" reg add 'HKCU\Software\Wine\Mac Driver' /v RetinaMode /d $mode /f >/dev/null 2>&1
for key in 'HKCU\Software\Wine\Fonts' 'HKCU\Control Panel\Desktop' 'HKLM\System\CurrentControlSet\Hardware Profiles\Current\Software\Fonts'; do
  "$W" reg add "$key" /v LogPixels /t REG_DWORD /d $dpi /f >/dev/null 2>&1
done
"$BUNDLE/bin/wineserver" -w
say "Retina mode is $1. Open GR2Analyst3 to see the change."
