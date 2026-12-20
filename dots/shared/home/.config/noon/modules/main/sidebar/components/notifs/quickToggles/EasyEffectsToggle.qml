import QtQuick
import Quickshell
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.services

QuickToggleButton {
    id: root

    visible: Mem.store.misc.systemCommands.indexOf("easyeffects") !== -1
    Component.onCompleted: NoonUtils.isProcRunning("easyeffects", _ => {
        if (root && !!_)
            root.toggled = _;
    })

    buttonName: "EasyEffects"
    buttonIcon: "graphic_eq"
    onClicked: {
        if (toggled) {
            toggled = !toggled;
            NoonUtils.execDetached(["pkill", "easyeffects"]);
        } else {
            toggled = !toggled;
            NoonUtils.execDetached(["easyeffects", "--gapplication-service"]);
        }
    }
}
