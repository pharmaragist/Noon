import QtQuick
import qs.common
import qs.common.widgets as Local

Local.Region {
    enabled: !Compositor.isHyprland && Mem.wm.blur && Mem.options.appearance.transparency.enabled && (target.color && target.color !== "transparent")
}
