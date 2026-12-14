#!/bin/zsh
# Brings an existing GR2Analyst-Mac install up to date: downloads the latest
# version of this project, then applies any new fixes to the install in the
# folder that holds it. Safe to run any time; fixes already applied are skipped.
#
# Usage (with GR2Analyst closed):  zsh GR2Analyst-Mac/update.sh

set -euo pipefail

say() { print -P "%F{cyan}==>%f $*"; }
ok()  { print -P "    %F{green}✓%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

REPO="${0:A:h}"
DEST="${REPO:h}"
BUNDLE="$DEST/engine/wswine.bundle"

[[ -d "$BUNDLE" && -d "$DEST/prefix" ]] || die "no GR2Analyst install found in $DEST
This script updates an existing install. To set one up, follow the steps in README.md."

if pgrep -f "$DEST/engine/" >/dev/null 2>&1 || pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit), then run this again."
fi

# 1. Get the latest version of this project, then run the new copy of this
#    script so the fixes below are always the latest ones.
if [[ -z "${GR2_UPDATED:-}" ]]; then
  if [[ -d "$REPO/.git" ]]; then
    say "Downloading the latest version"
    git -C "$REPO" pull --ff-only --quiet || die "couldn't download the update.
If you changed files in $REPO, undo those changes (or delete that folder and clone it again), then run this again."
  else
    say "Not a git clone, so using the files as they are"
  fi
  GR2_UPDATED=1 exec zsh "$REPO/update.sh" "$@"
fi

say "Updating the install in $DEST"

# 2. Fixes. Each one checks whether it's needed, so running twice is harmless.

# Scribble fix: patched Direct2D with round line joins (see d2d1-fix/).
D2D_SHA=a5a367101e952ec31f1ae890e1743317990d6cc80f7884a006ffab70fc27b102
D2D_DST="$BUNDLE/lib/wine/i386-windows/d2d1.dll"
if [[ "$(shasum -a 256 "$D2D_DST" 2>/dev/null | cut -d' ' -f1)" == "$D2D_SHA" ]]; then
  ok "Scribble fix already installed"
else
  echo "$D2D_SHA  $REPO/d2d1-fix/d2d1.dll" | shasum -a 256 -c - >/dev/null 2>&1 \
    || die "d2d1-fix/d2d1.dll is missing or damaged. Delete $REPO, clone it again, and rerun this."
  cp "$REPO/d2d1-fix/d2d1.dll" "$D2D_DST"
  ok "Scribble fix installed"
fi

say "Done. Open GR2Analyst3 as usual."
