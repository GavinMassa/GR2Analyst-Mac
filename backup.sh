#!/bin/zsh
# Saves your GR2Analyst settings to one file: preferences, polling feed,
# placefiles, color tables, panels and layout (the GRLevelX registry key and
# the GR2Analyst AppData folder). Radar and map caches are left out.
#
# Usage (with GR2Analyst closed):  zsh GR2Analyst-Mac/backup.sh [file.zip]
# Default file: GR2Analyst-settings-<date>.zip on your Desktop.

set -euo pipefail

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

REPO="${0:A:h}"
DEST="${REPO:h}"
BUNDLE="$DEST/engine/wswine.bundle"
export WINEPREFIX="$DEST/prefix" WINEDEBUG=-all

[[ -d "$BUNDLE" && -d "$WINEPREFIX" ]] || die "no GR2Analyst install found in $DEST"
if pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit) so it saves its settings, then run this again."
fi

OUT="${1:-$HOME/Desktop/GR2Analyst-settings-$(date +%Y-%m-%d-%H%M).zip}"
OUT="${OUT:A}"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/GR2Analyst-settings"
S="$tmp/GR2Analyst-settings"

say "Saving preferences"
"$BUNDLE/bin/wine" reg export 'HKCU\Software\GRLevelX' "Z:${S//\//\\}\\grlevelx.reg" /y >/dev/null 2>&1 \
  || die "couldn't read GR2Analyst's preferences"
"$BUNDLE/bin/wineserver" -w

say "Saving placefiles, color tables and panels"
roaming=( "$WINEPREFIX"/drive_c/users/*/AppData/Roaming/GRLevelX(N/) )
if (( ${#roaming} )); then
  cp -R "${roaming[1]}" "$S/Roaming-GRLevelX"
fi
echo "GR2Analyst-Mac settings backup, $(date)" > "$S/README.txt"

[[ -s "$S/grlevelx.reg" ]] || die "the preferences export came out empty"
ditto -c -k --norsrc --noextattr --keepParent "$S" "$OUT"
say "Saved to $OUT"
say "This file may include your GR2Analyst registration, so don't share it."
