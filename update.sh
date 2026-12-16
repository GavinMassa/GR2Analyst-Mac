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

TARBALL="${GR2_TARBALL:-https://github.com/GavinMassa/GR2Analyst-Mac/archive/refs/heads/main.tar.gz}"
REPO="${0:A:h}"
DEST="${REPO:h}"
BUNDLE="$DEST/engine/wswine.bundle"

[[ -d "$BUNDLE" && -d "$DEST/prefix" ]] || die "no GR2Analyst install found in $DEST
This script updates an existing install. To set one up, follow the steps in README.md."
[[ -f "$DEST/prefix/drive_c/Program Files (x86)/GRLevelX/GR2Analyst_3/gr2analyst.exe" ]] || die "the install in $DEST didn't finish: GR2Analyst itself isn't installed.
To finish it, run the install command again in that folder:
  cd ${(q)DEST} && curl -fsSL https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/get.sh | zsh"

if pgrep -f "$DEST/engine/" >/dev/null 2>&1 || pgrep -f 'gr2analyst\.exe' >/dev/null 2>&1; then
  die "GR2Analyst is running. Quit it (File > Exit), then run this again."
fi

# 1. Get the latest version of this project, then run the new copy of this
#    script so the fixes below are always the latest ones.
if [[ -z "${GR2_UPDATED:-}" ]]; then
  say "Downloading the latest version"
  if [[ -d "$REPO/.git" ]]; then
    git -C "$REPO" pull --ff-only --quiet || die "couldn't download the update.
If you changed files in $REPO, undo those changes (or delete that folder and set it up again), then run this again."
  else
    tmp="$(mktemp -d)"
    curl -fsSL "$TARBALL" | tar -xz -C "$tmp" --strip-components 1 \
      || { rm -rf "$tmp"; die "download failed. Check your internet connection and try again."; }
    [[ -f "$tmp/update.sh" ]] || { rm -rf "$tmp"; die "the download looks incomplete. Try again."; }
    rsync -a --delete "$tmp/" "$REPO/"
    rm -rf "$tmp"
  fi
  GR2_UPDATED=1 exec zsh "$REPO/update.sh" "$@"
fi

say "Updating the install in $DEST"

# 2. Fixes. Each one checks whether it's needed, so running twice is harmless.

# Keep Wine's game-controller driver from loading while this runs: in a
# version 4 install it would open the keyboard, and macOS would ask whether
# Terminal may receive keystrokes. (The fix below turns it off for good.)
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}winebus.sys=d"

# iCloud Drive: keep Wine's files (over 1 GB, changed constantly) on this Mac
# instead of uploading them. Only shown when the folder syncs with iCloud.
if NC="$(zsh "$REPO/launcher/no_cloud_sync.sh" "$DEST/engine" "$DEST/prefix" "$REPO")"; then
  case "$NC" in
    changed) ok "Wine's files no longer upload to iCloud Drive (they stay on this Mac)" ;;
    kept)    ok "Wine's files already kept out of iCloud Drive" ;;
  esac
else
  print -P "    %F{yellow}!%f Wine's files are still syncing with iCloud Drive; run this again when you're online"
fi

# Scribble fixes: patched Direct2D with round line joins and arcs (see d2d1-fix/).
D2D_SHA=9aef8946e2591582ab97935b6cb15daf805b3b374a41f22193c70f327b6681cf
D2D_DST="$BUNDLE/lib/wine/i386-windows/d2d1.dll"
if [[ "$(shasum -a 256 "$D2D_DST" 2>/dev/null | cut -d' ' -f1)" == "$D2D_SHA" ]]; then
  ok "Scribble fix already installed"
else
  echo "$D2D_SHA  $REPO/d2d1-fix/d2d1.dll" | shasum -a 256 -c - >/dev/null 2>&1 \
    || die "d2d1-fix/d2d1.dll is missing or damaged. Delete $REPO, set it up again, and rerun this."
  cp "$REPO/d2d1-fix/d2d1.dll" "$D2D_DST"
  ok "Scribble fix installed"
fi

# Smooth panning + no tearing: display add-on loaded by Wine's Mac driver (see display-fix/).
DF="$(zsh "$REPO/display-fix/apply.sh" "$BUNDLE")" || die "Could not install the smooth panning fix (display-fix/apply.sh)."
if [[ "$DF" == changed ]]; then ok "Smooth panning fix installed"; else ok "Smooth panning fix already installed"; fi

# Privacy and battery: turn off Wine's game-controller driver (GR2Analyst
# doesn't use controllers). Through SDL it polls for controllers all the
# time; without SDL (version 4) it opens every input device, the keyboard
# included, and macOS asks to let the app "receive keystrokes".
if grep -q '^"winebus.sys"=""' "$DEST/prefix/user.reg" 2>/dev/null; then
  ok "Game controller driver already off"
else
  WINEPREFIX="$DEST/prefix" WINEDEBUG=-all "$BUNDLE/bin/wine" reg add 'HKCU\Software\Wine\DllOverrides' /v winebus.sys /d '' /f >/dev/null 2>&1
  WINEPREFIX="$DEST/prefix" "$BUNDLE/bin/wineserver" -w
  grep -q '^"winebus.sys"=""' "$DEST/prefix/user.reg" || die "Couldn't turn off Wine's game controller driver. Quit GR2Analyst and run this again."
  ok "Game controller driver turned off (no more \"receive keystrokes\" prompt; saves battery)"
fi

# Retina mode (sharper display). Only turned on if it was never set, so
# anyone who switched it off with retina.sh keeps it off.
if grep -q '"RetinaMode"=' "$DEST/prefix/user.reg" 2>/dev/null; then
  ok "Retina setting already chosen"
else
  zsh "$REPO/retina.sh" on >/dev/null
  ok "Retina mode turned on (sharper display; undo with: zsh ${REPO:t}/retina.sh off)"
fi

# Saved images: Wine's Desktop folder points at the Mac Desktop.
if [[ "$(zsh "$REPO/launcher/link_desktop.sh" "$DEST/prefix")" == changed ]]; then
  ok "Saved images now go to your Mac Desktop"
else
  ok "Desktop folder already linked"
fi

# Launcher (run.sh): always refreshed from launcher/run.sh, which brings
# launcher changes such as the update notice.
sed "s|@REPO_DIR@|${REPO:t}|" "$REPO/launcher/run.sh" > "$DEST/run.sh.new"
chmod +x "$DEST/run.sh.new"
if cmp -s "$DEST/run.sh.new" "$DEST/run.sh"; then
  rm "$DEST/run.sh.new"
  ok "Launcher already up to date"
else
  mv "$DEST/run.sh.new" "$DEST/run.sh"
  ok "Launcher updated"
fi

# App: rebuilt if it's missing (e.g. after an install that stopped early).
if [[ ! -d "$DEST/GR2Analyst3.app" ]]; then
  zsh "$REPO/launcher/make_app.sh" "$DEST/GR2Analyst3.app" || die "couldn't build GR2Analyst3.app"
  ok "GR2Analyst3.app created"
fi

# App icon: the KMUX radar photo (older installs showed the default script
# icon or a low-resolution, off-center one).
if [[ "$(zsh "$REPO/launcher/set_icon.sh" "$DEST/GR2Analyst3.app" 2>/dev/null)" == changed ]]; then
  ok "App icon updated"
else
  ok "App icon already up to date"
fi

# Forget the last update check so the launcher looks again next time.
rm -f "$DEST/prefix/.gr2mac-update-check"

say "Done. You're on version $(cat "$REPO/VERSION"). Open GR2Analyst3 as usual."
