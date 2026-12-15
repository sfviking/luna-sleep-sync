#!/bin/bash
# Install independently of setup.sh so existing hosts need no SSH changes.
set -euo pipefail
cd "$(dirname "$0")"
dir="$HOME/.hammerspoon"
init="$dir/init.lua"
mkdir -p "$dir" "$HOME/Library/Logs"
tmp="$(mktemp -d "$dir/.luna-build.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
/usr/bin/cc -O2 -Wall -Wextra luna-cpu.c -o "$tmp/luna-cpu"
cp luna-watchdog.lua "$tmp/"
mv "$tmp/luna-cpu" "$tmp/luna-watchdog.lua" "$dir/"

line='lunaWatchdog = dofile(os.getenv("HOME") .. "/.hammerspoon/luna-watchdog.lua")'
touch "$init"
if ! grep -Fxq "$line" "$init"; then
  cp "$init" "$init.before-watchdog.bak"
  printf '\n%s\n' "$line" >> "$init"
fi
echo "Installed. Choose Reload Config in Hammerspoon to enable the Luna watchdog."
