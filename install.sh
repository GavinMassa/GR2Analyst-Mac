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
for d in engine prefix GR2Analyst3.app; do
  [[ ! -e "$DEST/$d" ]] || die "GR2Analyst is already set up in $DEST (found $d). To update it, run: zsh ${REPO:t}/update.sh"
done
say "Installing into $DEST using ${SETUP:t}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
CACHE="${GR2_CACHE:-$WORK/downloads}"
mkdir -p "$CACHE" "$DEST"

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

# 3b. Patched Direct2D (round line joins) so freehand scribbles don't spike.
#     Built from Wine 9.0 source + d2d1-fix/d2d1-round-joins.patch.
say "Installing the scribble fix (patched d2d1.dll)"
echo "a5a367101e952ec31f1ae890e1743317990d6cc80f7884a006ffab70fc27b102  $REPO/d2d1-fix/d2d1.dll" | shasum -a 256 -c - >/dev/null \
  || die "d2d1-fix/d2d1.dll is missing or damaged. Download the project again and retry."
cp "$REPO/d2d1-fix/d2d1.dll" "$BUNDLE/lib/wine/i386-windows/d2d1.dll"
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
"$WINE" "$SETUP" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART >/dev/null 2>&1 || true
"$BUNDLE/bin/wineserver" -w
APPDIR="$WINEPREFIX/drive_c/Program Files (x86)/GRLevelX/GR2Analyst_3"
[[ -f "$APPDIR/gr2analyst.exe" ]] || die "GR2Analyst install failed"

# 6. Launcher script and double-clickable app
sed "s|@REPO_DIR@|${REPO:t}|" "$REPO/launcher/run.sh" > "$DEST/run.sh"
chmod +x "$DEST/run.sh"

say "Building GR2Analyst3.app"
cat > "$WORK/launcher.applescript" <<'EOF'
-- Launches GR2Analyst 3 via run.sh in the same folder as this app
set appDir to do shell script "dirname " & quoted form of POSIX path of (path to me)
do shell script "nohup " & quoted form of (appDir & "/run.sh") & " > /dev/null 2>&1 &"
EOF
osacompile -o "$DEST/GR2Analyst3.app" "$WORK/launcher.applescript" >/dev/null 2>&1

# Use the program's own icon if python3 is available
if command -v python3 >/dev/null 2>&1 && python3 -c '' 2>/dev/null; then
  cat > "$WORK/exe_icon.py" <<'EOF'
"""Extract the first RT_GROUP_ICON from a PE file as a .ico. Usage: exe_icon.py in.exe out.ico"""
import struct, sys

data = open(sys.argv[1], 'rb').read()
pe = struct.unpack_from('<I', data, 0x3c)[0]
nsec = struct.unpack_from('<H', data, pe + 6)[0]
optsize = struct.unpack_from('<H', data, pe + 20)[0]
opt = pe + 24
magic = struct.unpack_from('<H', data, opt)[0]
dd = opt + (96 if magic == 0x10b else 112)
rsrc_rva = struct.unpack_from('<I', data, dd + 2 * 8)[0]
sections = []
for i in range(nsec):
    s = opt + optsize + i * 40
    vsize, va, rawsize, rawptr = struct.unpack_from('<IIII', data, s + 8)
    sections.append((va, max(vsize, rawsize), rawptr))

def off(rva):
    for va, size, raw in sections:
        if va <= rva < va + size:
            return rva - va + raw
    raise ValueError(hex(rva))

base = off(rsrc_rva)

def entries(dir_off):
    named, ids = struct.unpack_from('<HH', data, dir_off + 12)
    for i in range(named + ids):
        yield struct.unpack_from('<II', data, dir_off + 16 + i * 8)

def leaf(target):
    while target & 0x80000000:
        target = next(entries(base + (target & 0x7fffffff)))[1]
    rva, size = struct.unpack_from('<II', data, base + target)
    return data[off(rva):off(rva) + size]

types = dict(entries(base))
icons = dict(entries(base + (types[3] & 0x7fffffff)))
group = leaf(next(entries(base + (types[14] & 0x7fffffff)))[1])
count = struct.unpack_from('<H', group, 4)[0]
imgs = []
for i in range(count):
    w, h, cc, r, planes, bpp, size, nid = struct.unpack_from('<BBBBHHIH', group, 6 + i * 14)
    imgs.append(((w, h, cc, r, planes, bpp), leaf(icons[nid])))
out = struct.pack('<HHH', 0, 1, len(imgs))
pos = 6 + 16 * len(imgs)
for hdr, img in imgs:
    out += struct.pack('<BBBBHHII', *hdr, len(img), pos)
    pos += len(img)
out += b''.join(img for _, img in imgs)
open(sys.argv[2], 'wb').write(out)
EOF
  if python3 -I "$WORK/exe_icon.py" "$APPDIR/gr2analyst.exe" "$WORK/gr2.ico" 2>/dev/null \
     && sips -s format icns "$WORK/gr2.ico" --out "$WORK/gr2.icns" >/dev/null 2>&1; then
    cp "$WORK/gr2.icns" "$DEST/GR2Analyst3.app/Contents/Resources/applet.icns"
    # Newer macOS prefers the default script icon in Assets.car; drop it so
    # applet.icns (GR2Analyst's icon) is used.
    plutil -remove CFBundleIconName "$DEST/GR2Analyst3.app/Contents/Info.plist" 2>/dev/null || true
    rm -f "$DEST/GR2Analyst3.app/Contents/Resources/Assets.car"
  fi
fi
xattr -cr "$DEST/GR2Analyst3.app"
codesign --force -s - "$DEST/GR2Analyst3.app" 2>/dev/null || true

say "Done. Open $DEST/GR2Analyst3.app to start GR2Analyst."
say "On first launch, enter your own GR2Analyst registration key when asked."
