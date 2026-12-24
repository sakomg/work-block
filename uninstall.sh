#!/bin/bash
# Lifts the block and removes the command and the app. Keeps your hosts list.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "Run ./uninstall.sh without sudo, it will ask when needed." >&2; exit 1; }

if [ -x /usr/local/bin/work ]; then
  sudo /usr/local/bin/work on
  sudo rm /usr/local/bin/work
fi
pkill -x WorkBlock || true
rm -rf "$HOME/Applications/Work Block.app"

echo "Removed. Remove the Work Block extension in each work browser profile yourself."
echo "Your list and the extension files are still in ~/.config/work-block. Delete that folder if you do not need it."
