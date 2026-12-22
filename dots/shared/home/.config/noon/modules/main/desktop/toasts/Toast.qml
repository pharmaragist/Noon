import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets

Item {
    id: toast

    required property var modelData
    required property int index
    readonly property string status: modelData?.status ?? "normal"
    readonly property var style: {
        switch (status) {
        case "error":
            return {
                accent: Colors.colError,
                badge: Colors.colErrorContainer,
                symbol: Colors.colOnErrorContainer,
                shape: "Cookie9Sided",
                sound: "dialog-error"
            };
        case "success":
            return {
                accent: Colors.colSuccess,
                badge: Colors.colSuccessContainer,
                symbol: Colors.colOnSuccessContainer,
                shape: "Cookie9Sided",
                sound: "complete"
            };
        case "warning":
            return {
                accent: Colors.colTertiary,
                badge: Colors.colTertiaryContainer,
                symbol: Colors.colOnTertiaryContainer,
                shape: "Cookie12Sided",
                sound: "dialog-warning"
            };
        default:
            return {
                accent: Colors.colOnPrimaryContainer,
                badge: Colors.colPrimaryContainer,
                symbol: Colors.colOnPrimaryContainer,
                shape: "Cookie6Sided",
                sound: "device-added"
            };
        }
    }

    function dismiss() {
        Globals.common.toasts.data = Globals.common.toasts.data.filter(item => item.id !== modelData.id);
    }

    implicitHeight: Math.max(75, content.implicitHeight + Padding.massive * 2)
    Component.onCompleted: NoonUtils.playSound(style.sound)

    Timer {
        interval: toast.status === "error" ? 4000 : 2500
        running: !mouse.containsMouse
        onTriggered: toast.dismiss()
    }

    Rectangle {
        visible: toast.index > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: root.side === "top" ? parent.top : undefined
        anchors.bottom: root.side === "top" ? undefined : parent.bottom
        anchors.leftMargin: Padding.massive
        anchors.rightMargin: Padding.massive
        height: 1
        color: Colors.colOutline
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Padding.massive
        anchors.rightMargin: Padding.massive
        spacing: Padding.normal

        Rectangle {
            visible: toast.status !== "normal"
            Layout.preferredWidth: 3
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignVCenter
            radius: width / 2
            color: toast.style.accent
        }

        MaterialShapeWrappedSymbol {
            color: toast.style.badge
            colSymbol: toast.style.symbol
            shape: MaterialShape.Shape[toast.modelData.shape || toast.style.shape]
            text: toast.modelData.icon
            iconSize: 24
            implicitSize: 48
            fill: 1
        }

        ColumnLayout {
            id: content

            Layout.fillWidth: true
            spacing: Padding.tiny

            StyledText {
                Layout.fillWidth: true
                text: toast.modelData.message
                wrapMode: Text.Wrap
                color: Colors.colOnLayer2
                font: Fonts.request("title", "normal")
            }
            StyledText {
                Layout.fillWidth: true
                text: toast.modelData.title
                wrapMode: Text.Wrap
                color: Colors.colSubtext
                font: Fonts.request("main", "normal")
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: toast.dismiss()
    }
}
