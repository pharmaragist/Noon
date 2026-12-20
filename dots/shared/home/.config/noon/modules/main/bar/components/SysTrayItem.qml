import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.common
import qs.common.widgets
import qs.data

MouseArea {
    id: root

    required property SystemTrayItem item
    property int implicitSize: 20

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    implicitWidth: implicitSize
    implicitHeight: implicitSize

    onPressed: event => {
        if (event.button === Qt.LeftButton)
            item.activate();
        else if (event.button === Qt.RightButton && item.hasMenu)
            menu.toggle();
        event.accepted = true;
    }

    onEntered: {
        const base = item.tooltipTitle.length > 0 ? item.tooltipTitle : (item.title.length > 0 ? item.title : item.id);
        tooltip.text = item.tooltipDescription.length > 0 ? `${base} • ${item.tooltipDescription}` : base;
    }

    SysTrayMenu {
        id: menu

        trayItemMenuHandle: root.item.menu
        anchorItem: root
    }

    StyledIconImage {
        id: trayIcon

        anchors.centerIn: parent
        implicitSize: root.implicitSize
        tint: 0.5
        source: root.item.icon
    }

    PopupToolTip {
        id: tooltip

        extraVisibleCondition: root.containsMouse && !menu.isOpen
        alternativeVisibleCondition: extraVisibleCondition
        anchorEdges: Edges[({
                top: "Bottom",
                bottom: "Top",
                left: "Right",
                right: "Left"
            })[BarData.position]]
    }
}
