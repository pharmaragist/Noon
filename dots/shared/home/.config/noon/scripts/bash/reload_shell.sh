#!/bin/bash

killall -9 ydotool
killall -9 quickshell
killall -9 qs

QS_DISABLE_CRASH_HANDLER=1 qs -c "$HOME/.config/noon" 2>/dev/null
