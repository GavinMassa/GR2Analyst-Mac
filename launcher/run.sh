#!/bin/zsh
# Launch GR2Analyst 3 under the bundled Wine engine with DXMT.
# Installed by GR2Analyst-Mac (install.sh / update.sh); edits here get replaced.
D="${0:A:h}"
REPO_DIR="@REPO_DIR@"

# Update notice: at most once a day, compare this project's VERSION with the
# one on GitHub and, if there's a newer one, say how to update. Runs in the
# background and gives up quietly when offline.
update_check() {
  local stamp="$D/prefix/.gr2mac-update-check" mine latest cmd choice
  [[ -n "$(find "$stamp" -mtime -1 2>/dev/null)" ]] && return
  touch "$stamp"
  mine="$(cat "$D/$REPO_DIR/VERSION" 2>/dev/null)" || return
  latest="$(curl -fsS --max-time 5 "${GR2_VERSION_URL:-https://raw.githubusercontent.com/GavinMassa/GR2Analyst-Mac/main/VERSION}")" || return
  [[ "$mine" == <-> && "$latest" == <-> ]] && (( latest > mine )) || return
  cmd="cd ${(q)D} && zsh ${(q)REPO_DIR}/update.sh"
  choice="$(osascript -e 'on run argv' \
    -e 'display dialog "An update for GR2Analyst on Mac is available." & return & return & "To install it, quit GR2Analyst, open Terminal and run:" & return & return & item 1 of argv buttons {"Later", "Copy Command"} default button 2 with title "GR2Analyst-Mac" with icon note' \
    -e 'end run' "$cmd" 2>/dev/null)" || return
  [[ "$choice" == *"Copy Command"* ]] && print -rn -- "$cmd" | pbcopy
}
[[ -z "${GR2_NO_UPDATE_CHECK:-}" ]] && update_check >/dev/null 2>&1 &!

export WINEPREFIX="$D/prefix" WINEDEBUG="${WINEDEBUG:--all}"

# If Wine isn't running for this install, stop any of its background
# processes left over from a session that ended abruptly (they'd keep using
# CPU with nothing to do).
if ! pgrep -f "$D/engine/.*wineserver" >/dev/null 2>&1; then
  for pid in $(pgrep -f '/winetemp-[^/]*/[^/]*\.exe' 2>/dev/null); do
    cwd="$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')"
    [[ "$cwd" == "$WINEPREFIX"/* ]] && kill -9 "$pid" 2>/dev/null
  done
fi
cd "$WINEPREFIX/drive_c/Program Files (x86)/GRLevelX/GR2Analyst_3"
exec "$D/engine/wswine.bundle/bin/wine" gr2analyst.exe "$@"
