#!/usr/bin/env bash

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

pkill -x -SIGUSR2 foot >/dev/null 2>&1 &
pkill -x -SIGUSR2 ghostty >/dev/null 2>&1 &
pkill -x -SIGUSR1 nvim >/dev/null 2>&1 &
sh "$dir/reload_terminal.sh" >/dev/null 2>&1 &
sh "$dir/vscode-reload.sh" >/dev/null 2>&1 &
kitty +kitten themes --reload-in=all Noon >/dev/null 2>&1 &
python3 /usr/lib/noon-mirsal/mirsald pull-palette >/dev/null 2>&1 &
niri msg action load-config-file >/dev/null 2>&1 &
mmsg -d reload_config >/dev/null 2>&1 &

exit 0
