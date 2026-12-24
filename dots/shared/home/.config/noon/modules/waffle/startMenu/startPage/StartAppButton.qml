pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.modules.waffle.looks

WButton {
    id: root
    required property DesktopEntry desktopEntry

    property bool pinnedStart: false;
    property bool pinnedTaskbar: false;

    implicitWidth: 96
    implicitHeight: 84
    horizontalPadding: 0
    verticalPadding: 0
    contentItem: ColumnLayout {
        spacing: 3
        WAppIcon {
            Layout.topMargin: 12
            Layout.alignment: Qt.AlignHCenter
            iconName: root.desktopEntry.icon
            implicitSize: 34
            tryCustomIcon: false
        }
        WText {
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            text: root.desktopEntry.name
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignTop
        }
    }
    WToolTip {
        text: root.desktopEntry.name
    }

    altAction: () => {
        appMenu.popup()
    }

    WMenu {
        id: appMenu
        downDirection: true
        
        WMenuItem {
            visible: root.pinnedStart
            icon.name: "arrow-up-left"
            text: qsTr("Move to front")
            onTriggered: {
                void 0;
            }
        }
        WMenuItem {
            visible: root.pinnedStart
            icon.name: "arrow-left"
            text: qsTr("Move left")
            onTriggered: {
                void 0;
            }
        }
        WMenuItem {
            visible: root.pinnedStart
            icon.name: "arrow-right"
            text: qsTr("Move right")
            onTriggered: {
                void 0;
            }
        }
        WMenuItem {
            icon.name: root.pinnedStart ? "pin-off" : "pin"
            text: root.pinnedStart ? qsTr("Unpin from Start") : qsTr("Pin to Start")
            onTriggered: {
                void 0;
            }
        }
        WMenuItem {
            icon.name: root.pinnedTaskbar ? "pin-off" : "pin"
            text: root.pinnedTaskbar ? qsTr("Unpin from taskbar") : qsTr("Pin to taskbar")
            onTriggered: {
                void 0;
            }
        }
    }
}
