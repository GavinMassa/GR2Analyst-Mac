#!/bin/zsh
# Removes GR2Analyst-Mac: moves the whole install folder (GR2Analyst, Wine,
# settings and this project) to the Trash. Offers to back up settings first.
#
# Usage (with GR2Analyst closed):  zsh GR2Analyst-Mac/uninstall.sh

set -euo pipefail

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

REPO="${0:A:h}"
DEST="${REPO:h}"

[[ -d "$DEST/engine" || -d "$DEST/prefix" ]] || die "no GR2Analyst install found in $DEST"
[[ "$DEST" != "$HOME" && "$DEST" != / ]] || die "refusing to remove $DEST"
if pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit), then run this again."
fi

print "This moves this whole folder to the Trash:\n  $DEST"
print "Everything in it goes, including any files you added there yourself."
read -q "?Back up your GR2Analyst settings to the Desktop first? [y/n] " && { print; zsh "$REPO/backup.sh"; } || print
read -q "?Move $DEST to the Trash now? [y/n] " || { print "\nNothing was removed."; exit 0; }
print

WINEPREFIX="$DEST/prefix" "$DEST/engine/wswine.bundle/bin/wineserver" -k 2>/dev/null || true
cd /
T="$HOME/.Trash/${DEST:t}"
[[ ! -e "$T" ]] || T="$T $(date +%H.%M.%S)"
mv "$DEST" "$T" || die "couldn't move it to the Trash. You can drag $DEST to the Trash yourself."
say "Moved to the Trash. Empty the Trash to free the space."
