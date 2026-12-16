#!/bin/zsh
# Sets up GR2Analyst 3 on an Apple Silicon Mac using a CrossOver-based Wine
# engine plus DXMT (Direct3D 11 -> Metal). Everything is downloaded from its
# official GitHub release; you supply your own GR2Analyst installer and key.
#
# Usage: put gr2analyst_3_setup.exe in a folder, then in that folder run
#   curl -fsSL https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/get.sh | zsh
# which downloads this project there and runs this script. Or clone the repo
# into the folder yourself and run:  zsh GR2Analyst-Mac/install.sh
#   GR2Analyst is set up in that folder (the one holding this repo).
#   Optional: install.sh [path/to/setup.exe] [install-dir]
#   Set GR2_CACHE=/some/dir to keep and reuse the downloads.

set -euo pipefail
setopt extended_glob

# Pinned downloads: name|url|sha256
ENGINE="WS12WineCX24.0.7_7.tar.xz|https://github.com/Sikarugir-App/Engines/releases/download/v1.0/WS12WineCX24.0.7_7.tar.xz|203f9e9fd6c2cc77e6525d798a434ced326145db34a356355e05659d3445fd1c"
DEPS="wine-devel-11.23-macos-x64.tar.xz|https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.23/wine-devel-11.23-macos-x64.tar.xz|65b8b5c9a3efce2c9048e3f1210d2e16800266fd641b4ed608a74332fad23a40"
DXMT="dxmt-v0.81.tar.gz|https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz|476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3"

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

# Wine's server keeps a file open for every file, DLL and thread of each
# Windows program, but unlike those programs it never raises its own
# open-file limit. Terminal's default limit is 256, too low: started from
# this script (step 5), the server then can't load Wine's DLLs and the
# install hangs. Raise the limit for this script and what it starts.
NOFILE="$(ulimit -n)"
if [[ "$NOFILE" == <-> ]] && (( NOFILE < 10240 )); then
  ulimit -S -n 10240 2>/dev/null || ulimit -S -n "$(ulimit -Hn)" 2>/dev/null || true
fi

# Stop processes still running from this folder's Wine engine. An install
# that was interrupted can leave some behind, idle but never exiting.
stop_leftover_wine() {
  local lib="$DEST/engine/wswine.bundle/lib/wine/x86_64-unix/ntdll.so" pids
  [[ -f "$lib" ]] || return 0
  pids=( $(lsof -t "$lib" 2>/dev/null) ) || true
  (( ${#pids} )) && kill -9 $pids 2>/dev/null || true
}

REPO="${0:A:h}"
DEST="${2:-${REPO:h}}"
DEST="${DEST:A}"

if [[ $# -ge 1 ]]; then
  SETUP="${1:A}"
else
  # Newest GR2Analyst installer in the install folder (or the current folder)
  SETUP=( "$DEST"/(#i)gr2analyst*.exe(N.om[1]) "$PWD"/(#i)gr2analyst*.exe(N.om[1]) )
  SETUP="${SETUP[1]:-}"
  [[ -n "$SETUP" ]] || die "no GR2Analyst installer found in $DEST
Download gr2analyst_3_setup.exe from https://www.grlevelx.com/gr2analyst_3/ and put it in that folder, then run this again."
fi

[[ "$(uname -s)" == Darwin ]] || die "this script is for macOS"
[[ "$(sysctl -n hw.optional.arm64 2>/dev/null)" == 1 ]] || die "this script is for Apple Silicon (M-series) Macs"
[[ -f "$SETUP" ]] || die "installer not found: $SETUP"
arch -x86_64 /usr/bin/true 2>/dev/null || die "Rosetta 2 is required. Install it by running: softwareupdate --install-rosetta
then run this again."
APPDIR="$DEST/prefix/drive_c/Program Files (x86)/GRLevelX/GR2Analyst_3"
[[ ! -f "$APPDIR/gr2analyst.exe" ]] || die "GR2Analyst is already set up in $DEST. To update it, run: zsh ${REPO:t}/update.sh"
# Parts left by an install that didn't finish. GR2Analyst itself never got
# installed, so there are no settings to keep: remove them and start over.
if [[ -e "$DEST/engine" || -e "$DEST/prefix" || -e "$DEST/GR2Analyst3.app" || -e "$DEST/run.sh" ]]; then
  [[ ! -e "${APPDIR:h}" ]] || die "found a partial GR2Analyst install in $DEST. Move the engine and prefix folders out of it, then run this again."
  say "Clearing an earlier install that didn't finish"
  if [[ -x "$DEST/engine/wswine.bundle/bin/wineserver" && -d "$DEST/prefix" ]]; then
    WINEPREFIX="$DEST/prefix" "$DEST/engine/wswine.bundle/bin/wineserver" -k >/dev/null 2>&1 || true
  fi
  stop_leftover_wine
  for try in 1 2 3 4 5; do
    rm -rf "${DEST:?}/engine" "${DEST:?}/prefix" "${DEST:?}/GR2Analyst3.app" "${DEST:?}/run.sh" 2>/dev/null || true
    [[ -e "$DEST/engine" || -e "$DEST/prefix" ]] || break
    sleep 2   # iCloud can still be adding files to a folder being deleted
  done
  [[ ! -e "$DEST/engine" && ! -e "$DEST/prefix" ]] \
    || die "couldn't remove the engine and prefix folders left in $DEST. Delete them (keep the installer .exe), then run this again."
fi
say "Installing into $DEST using ${SETUP:t}"

WORK="$(mktemp -d)"
WINE_SESSION=
cleanup() {
  rm -rf "$WORK"
  # Stop the Wine session if the install ends early (see step 5)
  if [[ -n "$WINE_SESSION" ]]; then
    "$BUNDLE/bin/wineserver" -k >/dev/null 2>&1 || true
    stop_leftover_wine
  fi
}
trap cleanup EXIT
# Ctrl+C or a closed Terminal window: exit through cleanup, which zsh would
# skip if the signal ended the script
trap 'exit 130' INT TERM HUP
CACHE="${GR2_CACHE:-$WORK/downloads}"
mkdir -p "$CACHE" "$DEST"

# Keep Wine's files out of iCloud Drive: over 1 GB that Wine changes
# constantly. iCloud would upload all of it and could offload or rename it.
mkdir -p "$DEST/engine" "$DEST/prefix"
NOSYNC=( "$DEST/engine" "$DEST/prefix" )
[[ "${REPO:h}" == "$DEST" ]] && NOSYNC+=( "$REPO" )
if [[ "$(zsh "$REPO/launcher/no_cloud_sync.sh" "${NOSYNC[@]}" 2>/dev/null)" == changed ]]; then
  say "This folder syncs with iCloud Drive; Wine's files will stay on this Mac only"
fi

fetch() {
  local name url sha
  IFS='|' read -r name url sha <<< "$1"
  local file="$CACHE/$name"
  if [[ ! -f "$file" ]] || [[ "$(shasum -a 256 "$file" | cut -d' ' -f1)" != "$sha" ]]; then
    say "Downloading $name"
    curl -fL --progress-bar -o "$file" "$url"
  fi
  [[ "$(shasum -a 256 "$file" | cut -d' ' -f1)" == "$sha" ]] || die "checksum mismatch for $name"
  REPLY="$file"
}

fetch "$ENGINE"; ENGINE_TAR="$REPLY"
fetch "$DEPS";   DEPS_TAR="$REPLY"
fetch "$DXMT";   DXMT_TAR="$REPLY"

# 1. Wine engine (CrossOver 24 based; exports the macdrv hooks DXMT needs)
say "Unpacking Wine engine"
ENG="$DEST/engine"
mkdir -p "$ENG"
tar -xf "$ENGINE_TAR" -C "$ENG"
BUNDLE="$ENG/wswine.bundle"
[[ -x "$BUNDLE/bin/wine" ]] || die "unexpected engine layout"

# 2. Support libraries the engine expects from its wrapper app. The binaries
#    look in @loader_path/../../, i.e. engine/ for bin/* and
#    wswine.bundle/lib/ for lib/wine/x86_64-unix/*.so.
say "Installing support libraries"
tar -xf "$DEPS_TAR" -C "$WORK"
GLIB="$WORK/Wine Devel.app/Contents/Resources/wine/lib"
cp -a "$GLIB"/*.dylib "$ENG"/
cp -a "$GLIB"/GStreamer.framework/Versions/1.0/lib/*.dylib "$ENG"/
for f in "$ENG"/*.dylib; do
  ln -sf "../../${f:t}" "$BUNDLE/lib/${f:t}"
done

# 3. DXMT replaces Wine's d3d11/dxgi (its DLLs are marked as Wine builtins)
say "Installing DXMT"
tar -xzf "$DXMT_TAR" -C "$WORK"
DX="$WORK/v0.81"
for f in d3d11 dxgi d3d10core winemetal; do
  cp "$DX/i386-windows/$f.dll" "$BUNDLE/lib/wine/i386-windows/"
  cp "$DX/x86_64-windows/$f.dll" "$BUNDLE/lib/wine/x86_64-windows/"
done
cp "$DX/x86_64-windows/nvapi64.dll" "$DX/x86_64-windows/nvngx.dll" "$BUNDLE/lib/wine/x86_64-windows/"
cp "$DX/x86_64-unix/winemetal.so" "$BUNDLE/lib/wine/x86_64-unix/"

# 3b. Patched Direct2D: round line joins (no scribble spikes) and arcs (scribble circles).
#     Built from Wine 9.0 source + d2d1-fix/d2d1-scribble.patch.
say "Installing the scribble fix (patched d2d1.dll)"
echo "9aef8946e2591582ab97935b6cb15daf805b3b374a41f22193c70f327b6681cf  $REPO/d2d1-fix/d2d1.dll" | shasum -a 256 -c - >/dev/null \
  || die "d2d1-fix/d2d1.dll is missing or damaged. Download the project again and retry."
cp "$REPO/d2d1-fix/d2d1.dll" "$BUNDLE/lib/wine/i386-windows/d2d1.dll"

# 3c. Display add-on: smooth panning on Retina screens and no tearing (see display-fix/).
say "Installing the smooth panning fix"
zsh "$REPO/display-fix/apply.sh" "$BUNDLE" >/dev/null || die "Could not install the smooth panning fix (display-fix/apply.sh)."
xattr -dr com.apple.quarantine "$ENG" 2>/dev/null || true

# 4. Wine prefix and settings
export WINEPREFIX="$DEST/prefix" WINEDEBUG=-all
WINE="$BUNDLE/bin/wine"
say "Creating Wine prefix (takes a minute)"
"$WINE" wineboot -i >/dev/null 2>&1 || true
"$BUNDLE/bin/wineserver" -w
[[ -d "$WINEPREFIX/drive_c/windows" ]] || die "Wine prefix creation failed"

# Trackpad: send whole wheel notches so zoom doesn't race
"$WINE" reg add 'HKCU\Software\Wine\Mac Driver' /v UsePreciseScrolling /d n /f >/dev/null 2>&1
# Privacy and battery: turn off Wine's game-controller driver (GR2Analyst
# doesn't use controllers). Through SDL it polls for controllers all the
# time; without SDL it opens every input device, the keyboard included, and
# macOS then asks to let the app "receive keystrokes from any application".
"$WINE" reg add 'HKCU\Software\Wine\DllOverrides' /v winebus.sys /d '' /f >/dev/null 2>&1
# GR2Analyst: connect to the polling feed at startup (placefiles only load while connected)
"$WINE" reg add 'HKCU\Software\GRLevelX\GR2Analyst_3' /v AutoConnect /t REG_BINARY /d 01 /f >/dev/null 2>&1
# Retina: draw at full resolution with 2x scaling (GR2Analyst is DPI-aware).
# Switch off with: zsh GR2Analyst-Mac/retina.sh off
"$WINE" reg add 'HKCU\Software\Wine\Mac Driver' /v RetinaMode /d y /f >/dev/null 2>&1
for key in 'HKCU\Software\Wine\Fonts' 'HKCU\Control Panel\Desktop' 'HKLM\System\CurrentControlSet\Hardware Profiles\Current\Software\Fonts'; do
  "$WINE" reg add "$key" /v LogPixels /t REG_DWORD /d 192 /f >/dev/null 2>&1
done

# 5. GR2Analyst itself
say "Installing GR2Analyst"
# A Windows program can only open windows once Wine's desktop process has
# loaded the Mac display driver, and Wine stops waiting for that after 10
# seconds. On a busy Mac loading it can take longer, and the installer then
# failed with no windows. So: start one Wine session that stays up (-p),
# start its desktop, wait until the driver is loaded, and only then run the
# installer. (The server started here gets this script's open-file limit,
# raised at the top.)
"$BUNDLE/bin/wineserver" -w   # let the settings commands above finish first
desktop_state() {
  "$WINE" reg query 'HKLM\System\CurrentControlSet\Control\Video' /s 2>/dev/null \
    | grep -o -E 'GraphicsDriver|DriverError' | head -1 || true
}
start_wine_session() {
  "$BUNDLE/bin/wineserver" -p >/dev/null 2>&1 || true
  WINE_SESSION=1
  "$WINE" explorer.exe /desktop >/dev/null 2>&1 &!
  local t0=$SECONDS note=20 state
  while true; do
    state="$(desktop_state)"
    [[ -n "$state" ]] && break
    if (( SECONDS - t0 >= note )); then
      if (( note == 20 )); then
        print -r -- "    Waiting for Wine to start. Your Mac is busy, so this can take a few minutes."
        note=120
      else
        print -r -- "    Still waiting ($(( (SECONDS - t0) / 60 )) min)"
        (( note += 120 ))
      fi
    fi
    (( SECONDS - t0 < 600 )) || break
    sleep 2
  done
  sleep 3   # the desktop window comes up right after the driver loads
  [[ "$state" == GraphicsDriver ]]
}
stop_wine_session() {
  "$BUNDLE/bin/wineserver" -k >/dev/null 2>&1 || true   # also saves the registry
  "$BUNDLE/bin/wineserver" -w >/dev/null 2>&1 || true
  WINE_SESSION=
}
for try in 1 2 3; do
  if start_wine_session; then
    "$WINE" "$SETUP" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG="C:\\gr2-setup.log" >/dev/null 2>&1 || true
    why="The installer didn't finish"
  else
    why="Wine didn't start"
  fi
  stop_wine_session
  [[ -f "$APPDIR/gr2analyst.exe" ]] && break
  if (( try < 3 )); then
    print -r -- "    $why; trying again ($((try + 1)) of 3)"
  fi
done
if [[ ! -f "$APPDIR/gr2analyst.exe" ]]; then
  msg="GR2Analyst install failed after 3 tries. Run the same command again; if it fails again, please open an issue on GitHub"
  cp "$WINEPREFIX/drive_c/gr2-setup.log" "$DEST/gr2-setup.log" 2>/dev/null && msg+=" and attach $DEST/gr2-setup.log"
  die "$msg"
fi
rm -f "$WINEPREFIX/drive_c/gr2-setup.log"
zsh "$REPO/launcher/link_desktop.sh" "$WINEPREFIX" >/dev/null || true

# 6. Launcher script and double-clickable app
sed "s|@REPO_DIR@|${REPO:t}|" "$REPO/launcher/run.sh" > "$DEST/run.sh"
chmod +x "$DEST/run.sh"

say "Building GR2Analyst3.app"
zsh "$REPO/launcher/make_app.sh" "$DEST/GR2Analyst3.app" || die "couldn't build GR2Analyst3.app"

say "Done. Open $DEST/GR2Analyst3.app to start GR2Analyst."
say "On first launch, enter your own GR2Analyst registration key when asked."
