#!/bin/bash
# Installs the command, the browser extension files and the app. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" != 0 ] || { echo "Run ./install.sh without sudo, it will ask when needed." >&2; exit 1; }
[ "$(uname)" = Darwin ] || { echo "Work Block runs on macOS only." >&2; exit 1; }
xcode-select -p >/dev/null 2>&1 || { echo "Install the command line tools first: xcode-select --install" >&2; exit 1; }

CONFIG_DIR="$HOME/.config/work-block"
EXTENSION="$CONFIG_DIR/extension"
APP="$HOME/Applications/Work Block.app"

mkdir -p "$EXTENSION" "$HOME/Applications"
[ -e "$CONFIG_DIR/hosts.txt" ] || install -m 600 hosts.example.txt "$CONFIG_DIR/hosts.txt"
cp extension/* "$EXTENSION/"
if grep -qxF '# >>> work-block' /etc/hosts; then blocked=true; else blocked=false; fi
echo "{\"blocked\": $blocked}" > "$EXTENSION/state.json"

BUILD=$(mktemp -d)
trap 'rm -rf "$BUILD"' EXIT
mkdir -p "$BUILD/Work Block.app/Contents/MacOS" "$BUILD/Work Block.app/Contents/Resources"
swiftc -O -parse-as-library -swift-version 5 -target "$(uname -m)-apple-macosx13.0" \
  -o "$BUILD/Work Block.app/Contents/MacOS/WorkBlock" app/*.swift
cp app/Info.plist "$BUILD/Work Block.app/Contents/"
cp app/AppIcon.icns "$BUILD/Work Block.app/Contents/Resources/"
codesign --force --sign - "$BUILD/Work Block.app"
pkill -x WorkBlock || true
rm -rf "$APP"
mv "$BUILD/Work Block.app" "$APP"

sudo install -d /usr/local/bin
sudo install -o root -g wheel -m 755 work /usr/local/bin/work

echo
echo "Installed. Next: put your own hosts in the list, then load the extension in your work browser profiles."
echo "Hosts list: $CONFIG_DIR/hosts.txt"
echo "Extension:  $EXTENSION"
echo "App:        $APP"
