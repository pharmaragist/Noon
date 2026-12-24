pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks

Item {
    id: root

    signal closed

    required property Item contentItem
    property real visualMargin: 12
    property int closeAnimDuration: 150
    property bool revealFromSides: false
    property bool revealFromLeft: true

    function close() {
        closeAnim.start();
    }

    readonly property bool barAtBottom: true

    implicitHeight: contentItem.implicitHeight + visualMargin * 2
    implicitWidth: contentItem.implicitWidth + visualMargin * 2

    focus: true
    Keys.onPressed: event => { // Esc to close
        if (event.key === Qt.Key_Escape) {
            content.close();
        }
    }

    Item {
        id: panelContent
        anchors {
            left: (root.revealFromSides && !root.revealFromLeft) ? undefined : parent.left
            right: (root.revealFromSides && root.revealFromLeft) ? undefined : parent.right
            top: (!root.revealFromSides && root.barAtBottom) ? undefined : parent.top
            bottom: (!root.revealFromSides && !root.barAtBottom) ? undefined : parent.bottom
            margins: root.visualMargin
        }

        property real slideOffset: root.revealFromSides
            ? (root.revealFromLeft ? -(implicitWidth + root.visualMargin) : (implicitWidth + root.visualMargin))
            : (root.barAtBottom ? (implicitHeight + root.visualMargin) : -(implicitHeight + root.visualMargin))

        transform: Translate {
            x: root.revealFromSides ? panelContent.slideOffset : 0
            y: root.revealFromSides ? 0 : panelContent.slideOffset
        }

        Component.onCompleted: {
            openAnim.start();
        }

        PropertyAnimation {
            id: openAnim
            target: panelContent
            property: "slideOffset"
            to: 0
            duration: 200
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Looks.transition.easing.bezierCurve.easeIn
        }
        SequentialAnimation {
            id: closeAnim
            PropertyAnimation {
                target: panelContent
                property: "slideOffset"
                to: root.revealFromSides
                    ? (root.revealFromLeft ? -(panelContent.implicitWidth + root.visualMargin) : (panelContent.implicitWidth + root.visualMargin))
                    : (root.barAtBottom ? (panelContent.implicitHeight + root.visualMargin) : -(panelContent.implicitHeight + root.visualMargin))
                duration: root.closeAnimDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Looks.transition.easing.bezierCurve.easeOut
            }
            ScriptAction {
                script: {
                    root.closed();
                }
            }
        }
        implicitWidth: root.contentItem.implicitWidth
        implicitHeight: root.contentItem.implicitHeight
        children: [root.contentItem]
    }
}
