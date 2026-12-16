#!/bin/zsh
# Keeps folders out of iCloud Drive (and other File Provider sync such as
# Dropbox or OneDrive) by marking them with com.apple.fileprovider.ignore#P.
# The files stay on this Mac; they just aren't uploaded.
#
# Wine's engine and prefix are over 1 GB, and Wine changes files in them
# constantly. When the install folder is on an iCloud-synced Desktop, iCloud
# uploads all of it, can offload it with "Optimize Mac Storage", and can make
# conflict copies of files Wine replaces (such as "Desktop 2").
#
# Usage: no_cloud_sync.sh DIR...
# Prints "changed" if it newly marked a folder in a synced location, "kept" if
# such folders were already marked, and nothing if none is in a synced place.
# Exits 1 if a folder holds files that are only in the cloud and can't be
# downloaded right now (they must be on this Mac before the folder is marked).

ATTR='com.apple.fileprovider.ignore#P'

in_cloud() {
  local p="${1:A}"
  while [[ "$p" != / ]]; do
    xattr -p com.apple.file-provider-domain-id "$p" >/dev/null 2>&1 && return 0
    p="${p:h}"
  done
  return 1
}

state=
for d in "$@"; do
  [[ -d "$d" ]] || continue
  cloud=0; in_cloud "$d" && cloud=1
  if [[ "$(xattr -p "$ATTR" "$d" 2>/dev/null)" == 1 ]]; then
    (( cloud )) && [[ -z "$state" ]] && state=kept
    continue
  fi
  if (( cloud )); then
    # "Optimize Mac Storage" may have moved files off this Mac. Reading them
    # brings them back; after marking, iCloud would no longer fetch them.
    if [[ -n "$(find "$d" -flags +dataless -print -quit 2>/dev/null)" ]]; then
      find "$d" -type f -flags +dataless -exec cat {} + >/dev/null 2>&1
      [[ -z "$(find "$d" -flags +dataless -print -quit 2>/dev/null)" ]] || {
        print -u2 "Some files in ${d:t} are only in iCloud. Connect to the internet and try again."
        exit 1
      }
    fi
    state=changed
  fi
  xattr -w "$ATTR" 1 "$d" || exit 1
done
[[ -n "$state" ]] && echo "$state"
exit 0
