import QtQuick
import qs.common
import qs.common.widgets

StyledRect {
    id: root

    property Component contentItem: null
    readonly property alias content: contentLoader.item

    property string itemKey: ""
    property string activeDrawerKey: ""
    property real revealWidth: 54
    property bool enableGestures: true
    property bool enableRightGesture: true
    property bool enableLeftGesture: true
    property bool resetting: false

    property color leftActionColor: Colors.m3.m3primary
    property string leftActionIcon: "favorite"
    property bool leftActionFilled: false
    property bool toggleLeftFillOnClick: true
    property color leftActionIconColor: Colors.m3.m3onPrimary
    property var leftAction: () => {}
    property bool closeOnLeftAction: true

    property color rightActionColor: Colors.colError
    property string rightActionIcon: "delete"
    property bool rightActionFilled: true
    property bool toggleRightFillOnClick: false
    property color rightActionIconColor: Colors.colOnError
    property var rightAction: () => {}
    property bool resetOnRightAction: true

    property var clickAction: () => {}

    signal requestDrawerOpen
    signal requestDrawerClose

    readonly property bool canSwipeRight: enableGestures && enableRightGesture
    readonly property bool canSwipeLeft: enableGestures && enableLeftGesture
    readonly property bool hovered: cardArea.containsMouse
    readonly property bool pressed: cardArea.pressed
    readonly property bool isOpen: Math.abs(contentLayer.x) > 1
    readonly property real leftRevealProgress: Math.min(1, Math.max(0, contentLayer.x / revealWidth))
    readonly property real rightRevealProgress: Math.min(1, Math.max(0, -contentLayer.x / revealWidth))

    function snap(target) {
        wheelHandler.snap(target);
    }

    function resetDrawer() {
        resetting = true;
        settleTimer.stop();
        wheelHandler.scrolling = false;
        wheelHandler.virtualX = 0;
        contentLayer.x = 0;
        resetting = false;
        requestDrawerClose();
    }

    onItemKeyChanged: resetDrawer()
    onCanSwipeRightChanged: if (!canSwipeRight && contentLayer.x > 0) resetDrawer()
    onCanSwipeLeftChanged: if (!canSwipeLeft && contentLayer.x < 0) resetDrawer()
    onActiveDrawerKeyChanged: {
        if (activeDrawerKey !== itemKey && Math.abs(contentLayer.x) > 0)
            wheelHandler.snap(0);
    }

    radius: Rounding.large
    color: Colors.colLayer2
    clip: true

    StyledRect {
        id: leftLayer
        visible: root.canSwipeRight && contentLayer.x > 0.5
        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
        }
        width: Math.min(parent.width, Math.max(0, contentLayer.x + root.radius))
        radius: root.radius
        color: root.leftActionColor
        enableAnimations: false

        MouseArea {
            width: 40
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
                leftMargin: 7
            }
            cursorShape: Qt.PointingHandCursor
            enabled: root.canSwipeRight && root.leftRevealProgress > 0.6
            onClicked: {
                if (root.toggleLeftFillOnClick)
                    root.leftActionFilled = !root.leftActionFilled;
                if (root.closeOnLeftAction)
                    wheelHandler.snap(0);
                root.leftAction();
            }

            Symbol {
                anchors.centerIn: parent
                text: root.leftActionIcon
                font.pixelSize: 24
                fill: root.leftActionFilled ? 1 : 0
                color: root.leftActionIconColor
                opacity: 0.35 + 0.65 * root.leftRevealProgress
                scale: 0.72 + 0.28 * root.leftRevealProgress
            }
        }
    }

    StyledRect {
        id: rightLayer
        visible: root.canSwipeLeft && contentLayer.x < -0.5
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
        width: Math.min(parent.width, Math.max(0, -contentLayer.x + root.radius))
        radius: root.radius
        color: root.rightActionColor
        enableAnimations: false

        MouseArea {
            width: 40
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                rightMargin: 7
            }
            cursorShape: Qt.PointingHandCursor
            enabled: root.canSwipeLeft && root.rightRevealProgress > 0.6
            onClicked: {
                if (root.toggleRightFillOnClick)
                    root.rightActionFilled = !root.rightActionFilled;
                if (root.resetOnRightAction)
                    root.resetDrawer();
                else
                    wheelHandler.snap(0);
                root.rightAction();
            }

            Symbol {
                anchors.centerIn: parent
                text: root.rightActionIcon
                font.pixelSize: 24
                fill: root.rightActionFilled ? 1 : 0
                color: root.rightActionIconColor
                opacity: 0.35 + 0.65 * root.rightRevealProgress
                scale: 0.72 + 0.28 * root.rightRevealProgress
            }
        }
    }

    StyledRectangularShadow {
        target: contentLayer
        visible: (root.canSwipeRight && contentLayer.x > 0.5) || (root.canSwipeLeft && contentLayer.x < -0.5)
        z: 2
    }

    StyledRect {
        id: contentLayer
        z: 3
        width: parent.width
        height: parent.height
        radius: root.radius
        color: root.color
        clip: true
        enableAnimations: false

        Behavior on x {
            enabled: !wheelHandler.scrolling && !root.resetting
            SAnim {}
        }

        Loader {
            id: contentLoader
            anchors.fill: parent
            sourceComponent: root.contentItem
        }

        MouseArea {
            id: cardArea
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: root.isOpen ? wheelHandler.snap(0) : root.clickAction()
        }
    }

    Timer {
        id: settleTimer
        interval: 110
        onTriggered: {
            if (root.canSwipeLeft && contentLayer.x <= -root.revealWidth * 0.45)
                wheelHandler.snap(-root.revealWidth);
            else if (root.canSwipeRight && contentLayer.x >= root.revealWidth * 0.45)
                wheelHandler.snap(root.revealWidth);
            else
                wheelHandler.snap(0);
        }
    }

    WheelHandler {
        id: wheelHandler
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property bool scrolling: false
        property real virtualX: 0

        function snap(target) {
            scrolling = false;
            contentLayer.x = virtualX = target;
            if (target !== 0)
                root.requestDrawerOpen();
            else if (root.activeDrawerKey === root.itemKey)
                root.requestDrawerClose();
        }

        onWheel: event => {
            if (!scrolling) {
                scrolling = true;
                virtualX = contentLayer.x;
                if (root.canSwipeLeft || root.canSwipeRight)
                    root.requestDrawerOpen();
            }

            const dx = event.pixelDelta.x || event.angleDelta.x * 0.35;
            const candidate = virtualX + dx * 0.65;
            const dirEnabled = candidate < 0 ? root.canSwipeLeft : root.canSwipeRight;

            if (!dirEnabled) {
                virtualX = Math.max(-40, Math.min(40, virtualX + dx * 0.25));
                contentLayer.x = (virtualX * 14) / (Math.abs(virtualX) + 14);
            } else {
                const absV = Math.abs(virtualX);
                const pullingOut = (dx < 0 && virtualX <= 0) || (dx > 0 && virtualX >= 0);
                const gain = pullingOut ? (absV > root.revealWidth ? 0.22 : 0.65) : 0.85;
                virtualX = Math.max(-root.revealWidth - 80, Math.min(root.revealWidth + 80, virtualX + dx * gain));

                const nextAbs = Math.abs(virtualX);
                const sign = virtualX < 0 ? -1 : 1;
                if (nextAbs <= root.revealWidth) {
                    contentLayer.x = sign * Math.pow(nextAbs / root.revealWidth, 1.35) * root.revealWidth;
                } else {
                    const over = nextAbs - root.revealWidth;
                    contentLayer.x = sign * (root.revealWidth + (over * 22) / (over + 22));
                }
            }

            settleTimer.restart();
            event.accepted = true;
        }
    }
}
