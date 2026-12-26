import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets

Item {
    id: root

    property int baseHeight: 200
    property int expandedHeight: 400
    property bool expand: false
    property bool show: false
    property bool hint: false
    property bool floating: true
    property bool revealOnWheel: true
    property bool enableStagedReveal: true
    property bool bottomAreaReveal: false
    property int hoverHeight: 100
    property var contentItem
    property var finishAction
    property var colors: Colors

    property alias topRadius: bg.topRadius
    property alias scrim: scrim.visible
    property alias bgAnchors: bg.anchors
    property alias backgroundOpacity: bg.opacity
    property alias color: bg.color

    readonly property bool mouseOriented: Mem.options.interactions.mouseOriented ?? true
    readonly property bool reveal: show || bg.visible
    readonly property int targetHeight: expand && enableStagedReveal ? expandedHeight : baseHeight

    anchors.fill: parent
    clip: true

    onRevealChanged: if (!reveal && finishAction)
        finishAction()

    Rectangle {
        id: scrim

        z: -1
        anchors.fill: parent
        radius: Rounding.verylarge
        color: Colors.methods.transparentize(root.colors.colScrim, 0.24)
        opacity: root.reveal ? 1 : 0

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: root.show ? Qt.LeftButton : Qt.NoButton
            onClicked: root.show = false
        }

        Behavior on opacity {
            SAnim {}
        }
    }

    MouseArea {
        property int scrollSum: 0
        readonly property int threshold: 750

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.bottomAreaReveal ? root.hoverHeight : parent.height
        enabled: root.revealOnWheel
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        scrollGestureEnabled: root.revealOnWheel

        onWheel: wheel => {
            scrollSum += wheel.angleDelta.y;
            if (Math.abs(scrollSum) < threshold) {
                wheel.accepted = true;
                return;
            }
            if (scrollSum > 0) {
                if (!root.show) {
                    root.show = true;
                    root.expand = false;
                } else if (root.enableStagedReveal) {
                    root.expand = true;
                }
            } else if (root.expand && root.enableStagedReveal) {
                root.expand = false;
            } else {
                root.show = false;
            }
            scrollSum = 0;
            wheel.accepted = true;
        }
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Padding.huge
        height: ch.implicitHeight
        visible: root.mouseOriented && root.hint && !root.show
        opacity: root.show ? 0 : 1

        MouseArea {
            anchors.fill: parent
            onPressed: root.show = true
        }

        Behavior on opacity {
            Anim {}
        }

        CLayout {
            id: ch

            anchors.centerIn: parent
            opacity: 0.6
            spacing: 0

            Symbol {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Fonts.sizes.large
                color: Colors.colSubtext
                fill: 1
                text: "stat_2"
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Fonts.sizes.small
                color: Colors.colSubtext
                text: "Swipe"
            }
        }
    }

    StyledRect {
        id: bg

        z: 999
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Padding.large
        anchors.rightMargin: Padding.large
        height: root.targetHeight
        visible: bgShift.y < height
        topRadius: Rounding.verylarge
        bottomRadius: root.floating ? topRadius : 0
        color: root.colors.colLayer2
        data: root.contentItem

        transform: Translate {
            id: bgShift

            y: root.show ? (root.floating ? -Padding.large : 0) : bg.height

            Behavior on y {
                SAnim {}
            }
        }

        Component.onCompleted: if (contentItem && contentItem.parent)
            contentItem.anchors.fill = contentItem.parent

        Behavior on anchors.leftMargin {
            SAnim {}
        }
        Behavior on anchors.rightMargin {
            SAnim {}
        }
    }
}
