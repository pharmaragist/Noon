import QtQuick
import qs.common
import qs.common.widgets
import qs.services

QuickToggleButton {
    id: root

    visible: Mem.store.misc.systemCommands.indexOf("arya") !== -1
    Component.onCompleted: NoonUtils.isProcRunning("arya", _ => {
        if (root && !!_)
            root.toggled = _;
    })

    buttonName: "arya"
    buttonIcon: toggled ? "leak_add" : "leak_remove"
    onClicked: {
        if (toggled) {
            toggled = !toggled;
            NoonUtils.execDetached(["pkill", "arya"]);
        } else {
            toggled = !toggled;
            NoonUtils.execDetached(["arya"]);
        }
    }
}
