import qs
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.modules.waffle.looks
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: root

    Component.onCompleted: {
        lockButton.forceActiveFocus();
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 4

        WSessionScreenTextButton {
            id: lockButton
            focus: true
            text: qsTr("Lock")
            onClicked: {
                Globals.waffle.sessionOpen = false;
                Session.lock();
            }
            KeyNavigation.up: powerButton
            KeyNavigation.down: signOutButton
        }
        WSessionScreenTextButton {
            id: signOutButton
            focus: true
            text: qsTr("Sign out")
            onClicked: {
                Globals.waffle.sessionOpen = false;
                Session.logout();
            }
            KeyNavigation.up: lockButton
            KeyNavigation.down: changePasswordButton
        }

        WSessionScreenTextButton {
            id: changePasswordButton
            focus: true
            text: qsTr("Change password")
            onClicked: {
                Globals.waffle.sessionOpen = false;
                Session.changePassword();
            }
            KeyNavigation.up: signOutButton
            KeyNavigation.down: taskManagerButton
        }

        WSessionScreenTextButton {
            id: taskManagerButton
            focus: true
            text: qsTr("Task Manager")
            onClicked: {
                Globals.waffle.sessionOpen = false;
                Session.launchTaskManager();
            }
            KeyNavigation.up: signOutButton
            KeyNavigation.down: cancelButton
        }

        CancelButton {
            id: cancelButton
            Layout.fillWidth: true
            Layout.leftMargin: 5
            Layout.rightMargin: 5
            Layout.topMargin: 38
            onClicked: Globals.waffle.sessionOpen = false
            KeyNavigation.up: taskManagerButton
            KeyNavigation.down: powerButton
        }
    }

    RowLayout {
        anchors {
            bottom: parent.bottom
            right: parent.right
            bottomMargin: 21
            rightMargin: 31
        }
        PowerButton {
            id: powerButton
            KeyNavigation.up: cancelButton
            KeyNavigation.down: lockButton
        }
    }

    component CancelButton: WBorderlessButton {
        id: root
        implicitHeight: 32
        colBackground: Looks.darkColors.bg1Base
        colBackgroundHover: Qt.lighter(Looks.darkColors.bg1Base, 1.2)
        colBackgroundActive: Qt.lighter(Looks.darkColors.bg1Base, 1.1)
        colForeground: Looks.darkColors.fg

        property bool keyboardDown: false

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                keyboardDown = true;
                event.accepted = true;
            }
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                keyboardDown = false;
                root.clicked();
                event.accepted = true;
            }
        }

        contentItem: WText {
            text: qsTr("Cancel")
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Looks.font.pixelSize.large
            color: root.colForeground
        }

        Rectangle {
            visible: cancelButton.focus
            anchors {
                fill: parent
                margins: -3
            }
            radius: cancelButton.background.radius + 4
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"
        }
    }
}
