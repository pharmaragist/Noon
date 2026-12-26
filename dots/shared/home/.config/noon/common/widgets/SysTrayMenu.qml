import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.data
import qs.services

BlobPanel {
    id: root

    required property QsMenuHandle trayItemMenuHandle
    property Item anchorItem: null
    readonly property real menuPadding: 4
    readonly property real contentW: {
        let result = 0;
        for (let child of stackView.children)
            result = Math.max(child.implicitWidth, result);
        return result + menuPadding * 2;
    }
    readonly property real contentH: {
        let result = 0;
        for (let child of stackView.children)
            result = Math.max(child.implicitHeight, result);
        return result + menuPadding * 2;
    }

    side: BarData.position
    dismissOnOutside: true
    targetScreen: anchorItem?.QsWindow?.window?.screen ?? null
    length: horiz ? contentW : contentH
    depth: horiz ? contentH : contentW
    pos: {
        const win = anchorItem?.QsWindow?.window;
        if (!anchorItem || !panel || !win)
            return 0;
        const c = win.mapFromItem(anchorItem, anchorItem.width / 2, anchorItem.height / 2);
        if (!c)
            return 0;
        const span = horiz ? panel.width : panel.height;
        const offset = horiz ? (Exclusions.table.left ?? 0) : (Exclusions.table.top ?? 0);
        return Math.max(0, Math.min(span - length, (horiz ? c.x : c.y) + offset - length / 2));
    }

    onClosed: {
        active = false;
        while (stackView.depth > 1)
            stackView.pop();
    }

    MouseArea {
        acceptedButtons: Qt.BackButton | Qt.RightButton
        onPressed: event => {
            if (stackView.depth > 1) {
                stackView.pop();
                event.accepted = true;
            }
        }

        StackView {
            id: stackView

            anchors.fill: parent
            anchors.margins: root.menuPadding
            implicitWidth: currentItem.implicitWidth
            implicitHeight: currentItem.implicitHeight

            pushEnter: NoAnim {}

            pushExit: NoAnim {}

            popEnter: NoAnim {}

            popExit: NoAnim {}

            initialItem: SubMenu {
                handle: root.trayItemMenuHandle
            }
        }
    }

    property Component subMenuComponent: Component {
        SubMenu {}
    }

    component NoAnim: Transition {
        NumberAnimation {
            duration: 0
        }
    }

    component SubMenu: ColumnLayout {
        id: submenu

        required property QsMenuHandle handle
        property bool isSubMenu: false
        property bool shown: false

        opacity: shown ? 1 : 0
        Component.onCompleted: shown = true
        StackView.onActivating: shown = true
        StackView.onDeactivating: shown = false
        StackView.onRemoved: destroy()
        spacing: 0

        QsMenuOpener {
            id: menuOpener

            menu: submenu.handle
        }

        Loader {
            Layout.fillWidth: true
            visible: submenu.isSubMenu
            active: visible

            sourceComponent: RippleButton {
                id: backButton

                buttonRadius: Math.max(0, Rounding.veryhuge - root.menuPadding)
                horizontalPadding: 12
                implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
                implicitHeight: 36
                downAction: () => {
                    return stackView.pop();
                }

                contentItem: RowLayout {
                    spacing: 8

                    anchors {
                        verticalCenter: parent.verticalCenter
                        left: parent.left
                        right: parent.right
                        leftMargin: backButton.horizontalPadding
                        rightMargin: backButton.horizontalPadding
                    }

                    Symbol {
                        font.pixelSize: 20
                        text: "chevron_left"
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Back")
                    }
                }
            }
        }

        Repeater {
            id: menuEntriesRepeater

            property bool iconColumnNeeded: {
                for (let i = 0; i < menuOpener.children.values.length; i++) {
                    if (menuOpener.children.values[i].icon.length > 0)
                        return true;
                }
                return false;
            }
            property bool specialInteractionColumnNeeded: {
                for (let i = 0; i < menuOpener.children.values.length; i++) {
                    if (menuOpener.children.values[i].buttonType !== QsMenuButtonType.None)
                        return true;
                }
                return false;
            }

            model: menuOpener.children

            delegate: SysTrayMenuEntry {
                required property QsMenuEntry modelData

                forceIconColumn: menuEntriesRepeater.iconColumnNeeded
                forceSpecialInteractionColumn: menuEntriesRepeater.specialInteractionColumnNeeded
                menuEntry: modelData
                buttonRadius: Math.max(0, Rounding.veryhuge - root.menuPadding)
                onDismiss: root.close()
                onOpenSubmenu: handle => {
                    stackView.push(root.subMenuComponent.createObject(null, {
                        "handle": handle,
                        "isSubMenu": true
                    }));
                }
            }
        }

        Behavior on opacity {
            Anim {}
        }
    }
}
