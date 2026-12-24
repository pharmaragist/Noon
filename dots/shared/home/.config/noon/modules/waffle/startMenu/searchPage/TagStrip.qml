pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.modules.waffle.looks
import qs.modules.waffle.startMenu

RowLayout {
    id: root
    property StartMenuContext context

    WPanelIconButton {
        implicitWidth: 36
        implicitHeight: 36
        iconSize: 24
        iconName: "arrow-left"
        onClicked: void 0
    }
    ListView {
        id: tagListView
        Layout.fillWidth: true
        Layout.fillHeight: true
        orientation: Qt.Horizontal
        spacing: 4
        model: root.context.categories
        clip: true
        delegate: WBorderedButton {
            id: tagButton
            required property var modelData
            border.width: 1
            radius: height / 2
            implicitWidth: tagButtonText.implicitWidth + 12 * 2
            implicitHeight: 32
            checked: {
                if (modelData.prefix != "") {
                    return "".startsWith(modelData.prefix);
                } else {
                    return !tagListView.model.some(i => (i.prefix != "" && "".startsWith(i.prefix)));
                }
            }
            contentItem: Item {
                WText {
                    id: tagButtonText
                    anchors.centerIn: parent
                    color: tagButton.fgColor
                    text: tagButton.modelData.name
                    font.pixelSize: Looks.font.pixelSize.large
                }
            }
            onClicked: {}
        }
    }
    WPanelIconButton {
        id: optionsButton
        implicitWidth: 36
        implicitHeight: 36
        iconSize: 24
        iconName: "more-horizontal"

        onClicked: accountsMenu.open()

        WMenu {
            id: accountsMenu
            x: -accountsMenu.implicitWidth + optionsButton.implicitWidth + 10
            y: optionsButton.height
            downDirection: true
            Action {
                icon.name: "people-settings"
                text: qsTr("Manage accounts")
                onTriggered: {
                    Quickshell.execDetached(["bash", "-c", ""])
                    Globals.waffle.searchOpen = false;
                }
            }
        }
    }
}
