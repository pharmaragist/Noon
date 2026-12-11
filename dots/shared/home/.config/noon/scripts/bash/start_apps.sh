#!/bin/bash

dbus-update-activation-environment --systemd --all
kwalletd6 &

systemctl --user --no-block start graphical-session.target &
noon -d -n &
npc global trigger_autostart_apps &
foot --server &
wl-paste --watch cliphist store &
kdeconnectd &
