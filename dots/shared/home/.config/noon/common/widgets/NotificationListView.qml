import qs.common
import qs.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

StyledListView {
    id: root
    property bool popup: false
    property var popupProps: ({
        overshoot: 200,
        threshold: 20
    })

    spacing: Padding.small
    clip: true
    radius: Rounding.huge
    _model: root.popup ? Notifications.popupAppNameList : Notifications.appNameList

    delegate: NotificationGroup {
        required property int index
        required property var modelData
        readonly property var groupMap: root.popup ? Notifications.popupGroupsByAppName : Notifications.groupsByAppName

        anchors.left: parent?.left
        anchors.right: parent?.right
        notificationGroup: groupMap[modelData] ?? ({
            appName: modelData ?? "",
            appIcon: "",
            notifications: [],
            time: 0
        })
        dismissOvershoot: root.popupProps?.overshoot ?? 200
        dragConfirmThreshold: root.popupProps?.threshold ?? 20
        popup: root.popup
    }
}
