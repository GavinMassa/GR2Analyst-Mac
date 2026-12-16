#!/bin/zsh
# One-command setup, no git needed. In the folder that holds
# gr2analyst_3_setup.exe, run:
#
#   curl -fsSL https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/get.sh | zsh
#
# It downloads this project into ./GR2Analyst-Mac and runs install.sh.

set -euo pipefail
setopt extended_glob

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}error:%f $*" >&2; exit 1; }

TARBALL="${GR2_TARBALL:-https://github.com/GavinMassa/GR2Analyst-Mac/archive/refs/heads/main.tar.gz}"
HERE="$PWD"
REPO="$HERE/GR2Analyst-Mac"

[[ "$HERE" != "$HOME" ]] || die "run this inside your GR2Analyst folder, not your home folder.
First run:  cd ~/Desktop/GR2Analyst"

setup=( "$HERE"/(#i)gr2analyst*.exe(N.) )
(( ${#setup} )) || die "no GR2Analyst installer found in $HERE
Download gr2analyst_3_setup.exe from https://www.grlevelx.com/gr2analyst_3/ into this folder, then run the same command again."

# A finished install has GR2Analyst in its prefix. Without it, an earlier
# install didn't finish, and install.sh clears what it left and starts over.
[[ ! -f "$HERE/prefix/drive_c/Program Files (x86)/GRLevelX/GR2Analyst_3/gr2analyst.exe" ]] \
  || die "GR2Analyst is already set up here. To update it, run:  zsh GR2Analyst-Mac/update.sh"

say "Downloading GR2Analyst-Mac"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$TARBALL" | tar -xz -C "$tmp" --strip-components 1 \
  || die "download failed. Check your internet connection and try again."
[[ -f "$tmp/install.sh" ]] || die "the download looks incomplete. Try again."
mkdir -p "$REPO"
rsync -a --delete --exclude .git "$tmp/" "$REPO/"

zsh "$REPO/install.sh" </dev/null
