#!/usr/bin/env bash
set -e

CONF="/etc/modprobe.d/blacklist-nvidia.conf"
UNITS="nvidia-powerd nvidia-suspend nvidia-resume nvidia-hibernate nvidia-suspend-then-hibernate"

enable_gpu() {
    if pkexec sh -c "rm -f '$CONF' && systemctl unmask nvidia-fallback && systemctl enable $UNITS"; then
        notify-send -u normal -i video-display "NVIDIA GPU" "Enabled — reboot to apply"
    else
        notify-send -u critical -i dialog-error "NVIDIA GPU" "Failed to enable"
        exit 1
    fi
}

disable_gpu() {
    if pkexec sh -c "printf 'blacklist nvidia\nblacklist nvidia_drm\nblacklist nvidia_modeset\nblacklist nvidia_uvm\ninstall nvidia /bin/false\ninstall nvidia_drm /bin/false\ninstall nvidia_modeset /bin/false\ninstall nvidia_uvm /bin/false\n' > '$CONF' && systemctl mask nvidia-fallback && systemctl disable $UNITS"; then
        notify-send -u normal -i video-display "NVIDIA GPU" "Disabled — reboot to apply"
    else
        notify-send -u critical -i dialog-error "NVIDIA GPU" "Failed to disable"
        exit 1
    fi
}

case "${1:-}" in
    on) enable_gpu ;;
    off) disable_gpu ;;
    toggle) [ -f "$CONF" ] && enable_gpu || disable_gpu ;;
    *)
        echo "Usage: $(basename "$0") <on|off|toggle>" >&2
        exit 1
        ;;
esac
