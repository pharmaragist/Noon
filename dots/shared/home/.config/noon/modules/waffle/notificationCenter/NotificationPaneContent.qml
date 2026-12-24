import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.modules.waffle.looks

FooterRectangle {
    id: root
    anchors.fill: parent
    implicitHeight: 230

    ColumnLayout {
        id: contentLayout
        anchors.fill: parent
        anchors.margins: 4

        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.topMargin: 8

            spacing: 8

            WText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: qsTr("Notifications")
                font.pixelSize: Looks.font.pixelSize.large
            }

            SmallBorderedIconButton {
                icon.name: "alert-snooze"
                checked: Notifications.silent
                onClicked: {
                    void 0;
                }
            }

            SmallBorderedIconAndTextButton {
                visible: Notifications.list.length > 0
                iconVisible: false
                text: qsTr("Clear all")
                onClicked: {
                    Notifications.dismissAllNotifications();
                }
            }
        }

        WListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            model: Notifications.appNameList
            delegate: WNotificationGroup {
                required property int index
                required property var modelData
                width: ListView.view.width
                notificationGroup: Notifications.groupsByAppName[modelData]
            }

            EmptyPlaceholder {
                visible: Notifications.list.length === 0
                anchors.centerIn: parent
            }
        }
    }

    component EmptyPlaceholder: WText {
        horizontalAlignment: Text.AlignHCenter
        text: qsTr("No new notifications")
    }
}
