import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    readonly property var contentModel: [
        {
            "icon": "lock",
            "tooltip": qsTr("Lock"),
            "action": () => SessionService.lock(),
            "c": Colors.colSecondary,
            "hc": Colors.colSecondaryHover,
            "i": Colors.colOnSecondary,
            "shape": "Ghostish"
        },
        {
            "icon": "arrow_warm_up",
            "tooltip": qsTr("Reboot to UEFI"),
            "action": () => SessionService.rebootToFirmware(),
            "c": Colors.colPrimary,
            "hc": Colors.colPrimaryHover,
            "i": Colors.colOnPrimary,
            "shape": "Cookie6Sided"
        },
        {
            "icon": "logout",
            "tooltip": qsTr("Logout"),
            "action": () => SessionService.logout(),
            "c": Colors.colPrimaryContainer,
            "hc": Colors.colPrimaryContainerHover,
            "i": Colors.colOnPrimaryContainer,
            "shape": "PixelCircle"
        },
        {
            "icon": "restart_alt",
            "tooltip": qsTr("Restart"),
            "action": () => SessionService.reboot(),
            "c": Colors.colSuccess,
            "hc": Colors.colSuccessHover,
            "i": Colors.colOnSuccess,
            "shape": "Cookie9Sided"
        },
        {
            "icon": "dark_mode",
            "tooltip": qsTr("Sleep"),
            "action": () => SessionService.suspend(),
            "c": Colors.colTertiary,
            "hc": Colors.colTertiaryHover,
            "i": Colors.colOnTertiary,
            "shape": "Clover8Leaf"
        },
        {
            "icon": "power_settings_new",
            "tooltip": qsTr("Shutdown"),
            "action": () => SessionService.powerOff(),
            "c": Colors.colError,
            "hc": Colors.colErrorHover,
            "i": Colors.colOnError,
            "shape": "Bun"
        }
    ]

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Padding.large

        Repeater {
            model: ScriptModel {
                values: root.contentModel
            }
            delegate: MaterialShapeWrappedSymbol {
                required property var modelData
                readonly property int buttonSize: root.width * 0.86
                implicitSize: buttonSize
                color: eventArea.containsMouse ? modelData.hc : modelData.c
                iconSize: buttonSize * 0.6
                colSymbol: modelData.i
                text: modelData.icon
                shape: eventArea.containsMouse ? MaterialShape.Shape.Cookie12Sided : MaterialShape.Shape[modelData.shape]
                fill: eventArea.containsMouse ? 1 : 0
                MouseArea {
                    id: eventArea
                    z: 999
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.action()
                }
            }
        }
    }
}
