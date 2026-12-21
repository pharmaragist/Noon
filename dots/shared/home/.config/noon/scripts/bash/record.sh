#!/usr/bin/env bash

getdate() { date '+%Y-%m-%d_%H.%M.%S'; }
getaudio() { pactl list sources | grep 'Name' | grep 'monitor' | cut -d ' ' -f2 | head -n 1; }
getregion() { slurp -f '%wx%h+%x+%y'; }
getmon() { slurp -o -f '%o'; }

if pgrep -x "gpu-screen-reco" > /dev/null; then
    killall -SIGINT gpu-screen-recorder
    exit 0
fi

SAVEDIR="$(xdg-user-dir VIDEOS)"
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --dir) SAVEDIR="$2"; shift ;;
        --sound|--fullscreen) MODE="$1" ;;
    esac
    shift
done

mkdir -p "$SAVEDIR" && cd "$SAVEDIR" || exit
FILE="recording_$(getdate).mp4"
OPTS=(-f 60 -q ultra -tune performance -fallback-cpu-encoding no)

case "$MODE" in
    --sound)
        REGION="$(getregion)" || exit 1
        [[ -z "$REGION" ]] && exit 1
        exec gpu-screen-recorder "${OPTS[@]}" -w region -region "$REGION" -a "$(getaudio)" -o "$FILE"
        ;;
    --fullscreen)
        MON="$(getmon)" || exit 1
        [[ -z "$MON" ]] && exit 1
        exec gpu-screen-recorder "${OPTS[@]}" -w "$MON" -o "$FILE"
        ;;
    *)
        REGION="$(getregion)" || exit 1
        [[ -z "$REGION" ]] && exit 1
        exec gpu-screen-recorder "${OPTS[@]}" -w region -region "$REGION" -o "$FILE"
        ;;
esac
