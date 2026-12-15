#!/bin/zsh
# Restores GR2Analyst settings saved by backup.sh. Your current settings are
# saved first, next to this project, in case you want them back.
#
# Usage (with GR2Analyst closed):  zsh GR2Analyst-Mac/restore.sh path/to/GR2Analyst-settings-....zip

set -euo pipefail

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

REPO="${0:A:h}"
DEST="${REPO:h}"
BUNDLE="$DEST/engine/wswine.bundle"
export WINEPREFIX="$DEST/prefix" WINEDEBUG=-all

(( $# == 1 )) || die "tell it which backup to restore, for example:
  zsh ${REPO:t}/restore.sh ~/Desktop/GR2Analyst-settings-2026-12-15-1200.zip
(Tip: type the start of the command, then drag the .zip file onto the Terminal window.)"
ZIP="${1:A}"
[[ -f "$ZIP" ]] || die "file not found: $ZIP"
[[ -d "$BUNDLE" && -d "$WINEPREFIX" ]] || die "no GR2Analyst install found in $DEST"
if pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit), then run this again."
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "$ZIP" "$tmp" 2>/dev/null || die "couldn't open $ZIP"
S="$tmp/GR2Analyst-settings"
[[ -s "$S/grlevelx.reg" ]] || die "$ZIP isn't a GR2Analyst settings backup"

SAFETY="$DEST/settings-before-restore-$(date +%Y-%m-%d-%H%M%S).zip"
say "Saving your current settings first"
zsh "$REPO/backup.sh" "$SAFETY" >/dev/null || die "couldn't save your current settings, so nothing was changed"

say "Restoring preferences"
"$BUNDLE/bin/wine" reg delete 'HKCU\Software\GRLevelX' /f >/dev/null 2>&1 || true
"$BUNDLE/bin/wine" reg import "Z:${S//\//\\}\\grlevelx.reg" >/dev/null 2>&1 \
  || die "couldn't restore preferences. Your previous settings are in $SAFETY"
"$BUNDLE/bin/wineserver" -w

if [[ -d "$S/Roaming-GRLevelX" ]]; then
  say "Restoring placefiles, color tables and panels"
  user_dirs=( "$WINEPREFIX"/drive_c/users/*/AppData/Roaming(N/) )
  user_dirs=( ${user_dirs:#*/Public/*} )
  (( ${#user_dirs} )) || die "couldn't find the Wine user folder"
  rm -rf "${user_dirs[1]}/GRLevelX"
  cp -R "$S/Roaming-GRLevelX" "${user_dirs[1]}/GRLevelX"
fi

say "Done. Open GR2Analyst3 to use the restored settings."
say "Your settings from before the restore are in $SAFETY"
