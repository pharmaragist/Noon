#!/bin/sh
sed -nE 's|.*\](4;[0-9]+\|1[0-9]);#(..)(..)(..).*|\\033]\1;rgb:\2/\3/\4\\033\\\\|p' ~/.local/state/noon/user/generated/terminal/sequences.txt | tr -d '\n' | xargs -0 printf '%b' | tee /dev/pts/[0-9]* >/dev/null 2>&1
