import QtQuick
import Quickshell
import qs.common
import qs.common.widgets

PopupWindow {
    id: root

    required property Item anchorItem
    property string side: "right"
    property string text: ""
    property int triggerTick: 0
    property int durationMs: Mem.options.buddy.bubbleMs
    property bool suppressed: false
    property bool _open: false
    property string _shownText: ""

    readonly property bool active: _open && _shownText.length > 0 && !suppressed
    readonly property var hostWindow: anchorItem ? (anchorItem.QsWindow?.window ?? null) : null
    readonly property real shadowPad: 12

    onTriggerTickChanged: {
        if (!text.length || suppressed)
            return;
        _shownText = text;
        anchor.updateAnchor();
        _open = true;
        hideTimer.restart();
    }

    onSuppressedChanged: {
        if (!suppressed)
            return;
        hideTimer.stop();
        _open = false;
    }

    Timer {
        id: hideTimer
        interval: root.durationMs
        onTriggered: root._open = false
    }

    visible: root.active && root.hostWindow !== null && !root.suppressed
    color: "transparent"
    implicitWidth: Math.max(1, bubble.implicitWidth + root.shadowPad * 2)
    implicitHeight: Math.max(1, bubble.implicitHeight + root.shadowPad * 2)
    anchor.item: root.anchorItem
    anchor.edges: ({
            left: Edges.Right,
            right: Edges.Left,
            top: Edges.Bottom
        })[side] ?? Edges.Top
    anchor.gravity: anchor.edges

    ChatBubble {
        id: bubble
        anchors.centerIn: parent
        side: root.side
        text: root._shownText
        opacity: root.active ? 1 : 0
        scale: root.active ? 1 : 0.92
        color: Colors.colLayer3

        transform: Translate {
            x: root.active ? 0 : root.side === "left" ? -6 : root.side === "right" ? 6 : 0
            y: root.active ? 0 : root.side === "top" ? -6 : root.side === "bottom" ? 6 : 0
            Behavior on x {
                Anim {}
            }
            Behavior on y {
                Anim {}
            }
        }

        Behavior on opacity {
            Anim {}
        }
        Behavior on scale {
            Anim {}
        }
    }
}
