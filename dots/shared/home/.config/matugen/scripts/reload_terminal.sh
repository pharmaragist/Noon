#!/bin/sh
ptys=$(ps -u "$(id -u)" -o tty= | awk '/^pts\/[0-9]+$/ { print "/dev/" $1 }' | sort -u)
[ -n "$ptys" ] || exit 0
sed -nE 's|.*\](4;[0-9]+\|1[0-9]);#(..)(..)(..).*|\\033]\1;rgb:\2/\3/\4\\033\\\\|p' ~/.local/state/noon/user/generated/terminal/sequences.txt | tr -d '\n' | xargs -0 printf '%b' | tee $ptys >/dev/null 2>&1
