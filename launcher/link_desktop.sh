#!/bin/zsh
# Make Wine's Desktop folder your Mac Desktop, so images GR2Analyst saves to
# "Desktop" show up where you expect. (Wine already links Documents,
# Downloads, Pictures, Music and Videos; Desktop is left as a hidden folder.)
# Usage: zsh launcher/link_desktop.sh PREFIX   Prints "changed" if it changed anything.
set -euo pipefail
PREFIX="${1:?usage: link_desktop.sh PREFIX}"
changed=0
for u in "$PREFIX"/drive_c/users/*(N/); do
  [[ "${u:t}" == Public ]] && continue
  d="$u/Desktop"
  [[ -L "$d" ]] && continue
  if [[ -d "$d" ]]; then
    # Move anything already saved there onto the Mac Desktop (never overwrite).
    for f in "$d"/*(DN); do
      [[ -e "$HOME/Desktop/${f:t}" ]] || mv "$f" "$HOME/Desktop/"
    done
    # Anything left had a name clash; keep it rather than delete it.
    if [[ -n "$(ls -A "$d")" ]]; then mv "$d" "$d (old)"; else rmdir "$d"; fi
  fi
  ln -s "$HOME/Desktop" "$d"
  changed=1
done
(( changed )) && echo changed
exit 0
