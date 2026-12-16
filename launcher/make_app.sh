#!/bin/zsh
# Builds GR2Analyst3.app: a double-clickable app that starts run.sh from the
# folder the app is in, with the KMUX radar icon.
# Usage: make_app.sh /path/to/GR2Analyst3.app
set -euo pipefail

APP="${1:A}"
HERE="${0:A:h}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cat > "$work/launcher.applescript" <<'EOF'
-- Launches GR2Analyst 3 via run.sh in the same folder as this app
set appDir to do shell script "dirname " & quoted form of POSIX path of (path to me)
do shell script "nohup " & quoted form of (appDir & "/run.sh") & " > /dev/null 2>&1 &"
EOF
osacompile -o "$APP" "$work/launcher.applescript" >/dev/null 2>&1
[[ -d "$APP" ]] || exit 1

zsh "$HERE/set_icon.sh" "$APP" >/dev/null || true
xattr -cr "$APP"
codesign --force -s - "$APP" 2>/dev/null || true
