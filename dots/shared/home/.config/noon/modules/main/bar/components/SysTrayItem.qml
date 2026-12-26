import QtQuick
import Quickshell.Services.SystemTray
import qs.common.widgets

MouseArea {
    id: root

    property int implicitSize: 20

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    implicitWidth: implicitSize
    implicitHeight: implicitSize

    onPressed: event => {
        if (event.button === Qt.LeftButton)
            modelData.activate();
        else if (modelData.hasMenu)
            menu.toggle();
        event.accepted = true;
    }

    SysTrayMenu {
        id: menu

        trayItemMenuHandle: root.modelData.menu
        anchorItem: root
    }

    StyledIconImage {
        anchors.centerIn: parent
        implicitSize: root.implicitSize
        tint: 0.5
        source: root.modelData.icon
    }

    // TooltipPopup {
    //     text: [modelData.tooltipTitle || modelData.title || modelData.id, modelData.tooltipDescription].filter(Boolean).join("\n")
    //     extraVisibilityCondition: !menu.active
    //     hoverTarget: root
    // }
}
