#!/usr/bin/env bash
set -e

CONF="/etc/modprobe.d/blacklist-nvidia.conf"
UNITS=(nvidia-powerd nvidia-suspend nvidia-resume nvidia-hibernate nvidia-suspend-then-hibernate)

existing_units() {
    for u in "${UNITS[@]}"; do
        systemctl list-unit-files "${u}.service" --no-legend 2>/dev/null | grep -q . && printf '%s ' "$u"
    done
}

notify_reboot() {
    local state="$1"
    (
        if [ "$(notify-send -u normal -i video-display --action="reboot=Reboot Now" "NVIDIA GPU" "$state — reboot to apply")" = "reboot" ]; then
            systemctl reboot
        fi
    ) &
}

enable_gpu() {
    local active_units
    active_units=$(existing_units)
    if pkexec sh -c "rm -f '$CONF' && systemctl unmask nvidia-fallback 2>/dev/null || true; [ -n '$active_units' ] && systemctl enable $active_units || true"; then
        notify_reboot "Enabled"
    else
        notify-send -u critical -i dialog-error "NVIDIA GPU" "Failed to enable"
        exit 1
    fi
}

disable_gpu() {
    local active_units
    active_units=$(existing_units)
    if pkexec sh -c "printf 'blacklist nvidia\nblacklist nvidia_drm\nblacklist nvidia_modeset\nblacklist nvidia_uvm\ninstall nvidia /bin/false\ninstall nvidia_drm /bin/false\ninstall nvidia_modeset /bin/false\ninstall nvidia_uvm /bin/false\n' > '$CONF' && systemctl mask nvidia-fallback 2>/dev/null || true; [ -n '$active_units' ] && systemctl disable $active_units || true"; then
        notify_reboot "Disabled"
    else
        notify-send -u critical -i dialog-error "NVIDIA GPU" "Failed to disable"
        exit 1
    fi
}

case "${1:-}" in
    on) enable_gpu ;;
    off) disable_gpu ;;
    toggle) [ -f "$CONF" ] && enable_gpu || disable_gpu ;;
    status) [ -f "$CONF" ] && echo "off" || echo "on" ;;
    *)
        echo "Usage: $(basename "$0") <on|off|toggle|status>" >&2
        exit 1
        ;;
esac
