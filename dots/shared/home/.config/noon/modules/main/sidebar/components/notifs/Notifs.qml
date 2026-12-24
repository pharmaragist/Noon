import QtQuick
import qs.common
import qs.common.widgets
import "widgets"
import "pages"
import "dialogs"

SidebarItemContainer {
    id: root

    readonly property string currentStyle: Mem.options.sidebar.notifs.style ?? "Default"
    readonly property string currentPagePath: "pages/" + currentStyle + ".qml"

    StyledLoader {
        id: styleLoader
        anchors.fill: parent
        source: Qt.resolvedUrl(root.currentPagePath)
    }

    StyledLoader {
        id: dialogLoader
        anchors.fill: parent
        visible: true
        active: Globals.main.dialogs.current.length > 0
        source: Qt.resolvedUrl("dialogs/" + Globals.main.dialogs.current + "Dialog.qml")
        onLoaded: {
            _item.show = true;
            _item.finishAction = () => Globals.main.dialogs.current = "";
        }
    }
}
