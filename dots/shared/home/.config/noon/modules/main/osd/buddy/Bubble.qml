import QtQuick
import QtQuick.Effects
import Quickshell
import qs.common
import qs.common.widgets

PopupWindow {
    id: root

    required property Item anchorItem
    property string side: "right"
    property string text: ""
    property int triggerTick: 0
    property int durationMs: Mem.buddy.options.bubbleMs
    property bool suppressed: false
    property bool _open: false
    property string _shownText: ""

    readonly property bool active: _open && _shownText.length > 0 && !suppressed
    readonly property var hostWindow: anchorItem ? (anchorItem.QsWindow?.window ?? null) : null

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
    implicitWidth: pill.implicitWidth + 32
    implicitHeight: pill.implicitHeight + 32
    anchor.item: root.anchorItem
    anchor.edges: ({
            left: Edges.Right,
            right: Edges.Left,
            top: Edges.Bottom
        })[side] ?? Edges.Top
    anchor.gravity: anchor.edges

    Rectangle {
        id: pill
        anchors.centerIn: parent
        radius: 999
        color: Colors.colLayer2
        implicitWidth: label.contentWidth + 24
        implicitHeight: label.contentHeight + 14
        opacity: root.active ? 1 : 0
        scale: root.active ? 1 : 0.92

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

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colors.colShadow
            shadowBlur: 0.75
            blurMax: 16
            shadowVerticalOffset: 3
            shadowOpacity: 0.28
        }

        Behavior on opacity {
            Anim {}
        }
        Behavior on scale {
            Anim {}
        }

        StyledText {
            id: label
            anchors.centerIn: parent
            text: root._shownText
            color: Colors.colOnLayer1
            font: Fonts.request("main", "small")
        }
    }
}
