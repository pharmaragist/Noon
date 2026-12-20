import QtQuick
import Quickshell
import qs.common
import qs.data
import qs.services

QtObject {
    id: root

    property bool active: false
    property int closeDelay: 0
    property string side: "right"
    property real pos: NaN
    property real length: 200
    property real depth: 100
    property var targetScreen: MonitorsInfo?.focused ?? null
    property bool dismissOnOutside: false
    property bool toggleOnStrip: false
    property bool fill: true
    property string style: "bulge"
    property real dimAround: 0
    property real gap: 8
    property bool snap: false
    property bool lazy: false
    property Component contentComponent: null
    property bool hovered: false
    property bool reloading: false
    property var blob: null
    property var blobHover: null
    default property Item content: loader.item
    readonly property bool horiz: side === "top" || side === "bottom"
    readonly property bool isOpen: blob?.open ?? false
    readonly property bool shown: blob ? (blob.open || blob.e > 0) : false
    readonly property var panel: {
        const b = Exclusions.borders;
        if (b?.addBlob)
            return b;
        const scr = Array.isArray(targetScreen) ? targetScreen[0] : targetScreen;
        return Array.from(b?.instances ?? []).find(p => p.screen === scr);
    }

    signal opened
    signal closed
    signal hidden
    signal dismissed

    function open() {
        if (!panel || !content)
            return;
        if (!blob) {
            blob = panel.addBlob({
                side: side,
                toggleOnStrip: toggleOnStrip
            });
            blob.length = Qt.binding(() => Math.round(root.length));
            blob.depth = Qt.binding(() => Math.round(root.depth));
            blob.dismissOnOutside = Qt.binding(() => root.dismissOnOutside);
            blob.style = Qt.binding(() => root.style);
            blob.dimAround = Qt.binding(() => root.dimAround);
            blob.gap = Qt.binding(() => root.gap);
            blob.snap = Qt.binding(() => root.snap);
            blob.pos = Qt.binding(() => {
                if (!root.panel)
                    return 0;
                const span = root.horiz ? root.panel.width : root.panel.height;
                return Math.round(isNaN(root.pos) ? (span - blob.length) / 2 : root.pos);
            });
            content.parent = blob.area;
            if (fill)
                content.anchors.fill = blob.area;
            else
                content.anchors.centerIn = blob.area;
            blobHover = hoverComp.createObject(blob.hit);
        }
        blob.open = true;
    }

    function close() {
        if (blob)
            blob.open = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function releaseContent() {
        if (!content)
            return;
        content.anchors.fill = null;
        content.anchors.centerIn = null;
        content.parent = null;
    }

    function teardown() {
        closeTimer.stop();
        blobHover?.destroy();
        hovered = false;
        if (!contentComponent)
            releaseContent();
        blob?.destroy();
        blobHover = blob = null;
        if (contentComponent) {
            reloading = true;
            reloading = false;
        }
    }

    function reset() {
        teardown();
        if (active)
            open();
    }

    onActiveChanged: {
        if (active) {
            closeTimer.stop();
            open();
        } else if (closeDelay > 0) {
            closeTimer.restart();
        } else {
            close();
        }
    }
    onHidden: if (lazy)
        Qt.callLater(() => {
            if (blob && !blob.open && blob.e === 0)
                teardown();
        })
    onContentChanged: if (active && !blob)
        open()
    onPanelChanged: if (active && !blob)
        open()
    onTargetScreenChanged: reset()
    onSideChanged: reset()
    Component.onCompleted: if (active)
        open()
    Component.onDestruction: {
        blobHover?.destroy();
        blobHover = null;
        if (!blob)
            return;
        blob.length = blob.length;
        blob.depth = blob.depth;
        blob.pos = blob.pos;
        blob.dismissOnOutside = false;
        blob.destroyOnClose = true;
        blob.open = false;
    }

    readonly property Component hoverComp: HoverHandler {
        onHoveredChanged: root.hovered = hovered
    }

    property LazyLoader loader: LazyLoader {
        id: loader
        active: !!root.contentComponent && !root.reloading && (!root.lazy || root.active || root.shown)
        component: root.contentComponent
    }

    property Timer closeTimer: Timer {
        interval: root.closeDelay
        onTriggered: root.close()
    }

    property Connections blobWatch: Connections {
        target: root.blob
        function onEChanged() {
            if (root.blob && !root.blob.open && root.blob.e === 0)
                root.hidden();
        }
        function onOpenChanged() {
            if (!root.blob)
                return;
            if (root.blob.open) {
                root.opened();
            } else {
                root.closed();
                if (root.active)
                    root.dismissed();
            }
        }
    }
}
