import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

Scope {
    Variants {
        model: MonitorsInfo.main

        MobileBlobPanel {
            id: root

            required property var modelData
            targetScreen: modelData
            active: (!Notifications.silent && model.length > 0) || editMode
            persistKey: "notifs"
            side: "left"
            length: listview.contentHeight + Padding.small * 2
            depth: Sizes.notificationPopupWidth ?? 0
            pos: (panel?.width ?? 0) - length
            lazy: true

            readonly property var model: {
                const stub = [
                    {
                        appName: "System Notifications",
                        appIcon: "",
                        time: 0
                    }
                ];

                return root.editMode ? stub : Notifications.popupAppNameList;
            }

            FocusScope {
                StyledListView {
                    id: listview

                    property int dragIndex: -1
                    property real dragDistance: 0

                    function resetDrag() {
                        dragIndex = -1;
                        dragDistance = 0;
                    }

                    anchors.fill: parent
                    anchors.margins: Padding.small
                    hint: false
                    verticalLayoutDirection: root.liveSide === "top" ? ListView.TopToBottom : ListView.BottomToTop
                    reuseItems: false
                    spacing: 0
                    _model: root.model
                    delegate: NotificationPopupGroup {
                        required property int index
                        required property var modelData

                        notificationGroup: Notifications.popupGroupsByAppName[modelData]
                        anchors.left: parent?.left
                        anchors.right: parent?.right

                        Rectangle {
                            visible: index > 0
                            anchors.top: root.liveSide === "top" ? parent.top : undefined
                            anchors.bottom: root.liveSide === "top" ? undefined : parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitWidth: 300
                            height: 1
                            color: Colors.colOutline
                        }
                    }
                }
            }
        }
    }
}
