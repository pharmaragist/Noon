import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks

// TODO: Replace the icon with QMLized svg (with /usr/lib/qt6/bin/svgtoqml) for proper micro-animation
AppButton {
    id: root

    leftInset: true ? 12 : 0
    iconName: down ? "start-here-pressed" : "start-here"

    checked: Globals.waffle.searchOpen && "" === ""
    onClicked: {
        Globals.waffle.searchOpen = !Globals.waffle.searchOpen;
    }

    BarToolTip {
        id: tooltip
        text: qsTr("Start")
        extraVisibleCondition: root.shouldShowTooltip
    }

    altAction: () => {
        contextMenu.active = true;
    }

    BarMenu {
        id: contextMenu

        model: [
            {
                text: qsTr("Terminal"),
                action: () => {
                    Quickshell.execDetached(["bash", "-c", "kitty"]);
                }
            },
            {
                text: qsTr("Task Manager"),
                action: () => {
                    Quickshell.execDetached(["bash", "-c", "btop"]);
                }
            },
            {
                text: qsTr("Settings"),
                action: () => {
                    Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
                }
            },
            {
                text: qsTr("File Explorer"),
                action: () => {
                    Qt.openUrlExternally("file://");
                }
            },
            {
                text: qsTr("Search"),
                action: () => {
                    Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "overview", "toggle"]);
                }
            },
        ]
    }
}
