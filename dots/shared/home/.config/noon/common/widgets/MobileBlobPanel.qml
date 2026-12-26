import QtQuick
import qs.common
import qs.common.widgets
import qs.data
import qs.services

BlobPanel {
    id: root

    property real contentWidth: horiz ? length : depth
    property real contentHeight: horiz ? depth : length
    property real detachDistance: 80
    property real resistance: 0.25
    property real cornerSnap: 40
    property string persistKey: ""
    property bool fullScreen: false
    property bool movable: editMode
    property int hoverCursorShape: Qt.OpenHandCursor
    property var docked: Mem.states.desktop.blobs.mobileData?.[persistKey] ?? null
    property var bannedSides: []
    readonly property bool editMode: Globals.main?.editMode ?? false
    readonly property var allowedSides: ["top", "right", "bottom", "left"].filter(s => !bannedSides.includes(s))
    readonly property string wantedSide: docked?.side ?? side
    readonly property string dockSide: allowedSides.includes(wantedSide) ? wantedSide : allowedSides[0] ?? wantedSide
    readonly property real along: docked?.along ?? pos
    property real fx: 0
    property real fy: 0
    property real peel: 0
    property real lift: 1
    property rect origin
    property point goal
    property real tug: 0
    property real stretch: 0
    property bool dragging: false
    property bool detached: false
    readonly property string liveSide: dragging && detached ? nearestSide(fx, fy) : dockSide
    readonly property bool dockHoriz: dockSide === "top" || dockSide === "bottom"
    property bool resizableW: false
    property bool resizableH: false
    property bool resizing: false
    property size minSize: Qt.size(100, 100)
    property size maxSize: Qt.size(10000, 10000)
    readonly property bool farEnd: !!blob?.parent && !isNaN(along) && restAlong() >= clamp(Infinity, dockHoriz, blob.length, 0) - 1
    readonly property bool flipX: dockHoriz ? farEnd : dockSide === "right"
    readonly property bool flipY: dockHoriz ? dockSide === "bottom" : farEnd

    signal resized(real w, real h)
    signal resizeEnded(bool save)
    signal resizeReset(bool w, bool h)

    function restAlong() {
        if (!blob || !blob.parent)
            return;
        if (fullScreen)
            return 0;
        const span = dockHoriz ? blob.parent.width : blob.parent.height;
        const fallback = isNaN(along) ? Math.round((span - blob.length) / 2) : clamp(along, dockHoriz, blob.length, 0);
        return clamp(alignedPos(span, blob.length, dockHoriz, fallback), dockHoriz, blob.length, 0);
    }
    function dockPoint() {
        const p = blob.parent, a = restAlong(), d = blob.m + (style === "float" ? gap : 0);
        if (dockHoriz)
            return Qt.point(a, dockSide === "top" ? d : p.height - d - contentHeight);
        return Qt.point(dockSide === "left" ? d : p.width - d - contentWidth, a);
    }

    function clamp(v, horizontal, size, inset) {
        const p = blob.parent;
        const min = (horizontal ? p.margins.left : p.margins.top) + inset;
        const max = (horizontal ? p.width - p.margins.right : p.height - p.margins.bottom) - size - inset;
        return Math.max(min, Math.min(max, v));
    }

    function snapEnd(v, horizontal, size) {
        const inset = style === "float" ? gap : 0;
        const min = clamp(-Infinity, horizontal, size, inset), max = clamp(Infinity, horizontal, size, inset);
        return v - min < cornerSnap ? min : max - v < cornerSnap ? max : v;
    }

    function attach() {
        const b = blob;
        if (!b || b.mobile)
            return;
        b.mobile = true;
        b.frozen = true;
        b.side = Qt.binding(() => root.dockSide);
        b.length = Qt.binding(() => Math.round(root.fullScreen ? (root.dockHoriz ? b.parent?.width : b.parent?.height) ?? 0 : root.dockHoriz ? root.contentWidth : root.contentHeight));
        b.depth = Qt.binding(() => Math.round(root.fullScreen ? (root.dockHoriz ? b.parent?.height : b.parent?.width) ?? 0 : (root.dockHoriz ? root.contentHeight : root.contentWidth) + root.stretch));
        b.pos = Qt.binding(() => Math.round(root.restAlong() + root.tug));
        b.gap = Qt.binding(() => !root.fullScreen && root.style === "float" ? root.gap : 0);
        b.snap = Qt.binding(() => root.snap || root.dragging || root.detached || root.resizing);
        b.freeRect = Qt.binding(() => Qt.rect(Math.round(root.fx), Math.round(root.fy), Math.round(root.mix(root.origin.width, root.contentWidth)), Math.round(root.mix(root.origin.height, root.contentHeight))));
        b.peel = Qt.binding(() => root.peel);
        b.free = Qt.binding(() => root.detached);
        hoverCursor.createObject(b.area);
        mover.createObject(b.area);
        handles.createObject(b.area);
    }

    function mix(a, b) {
        return a + (b - a) * lift;
    }

    function place() {
        if (!dragging || !detached)
            return;
        fx = mix(origin.x, goal.x);
        fy = mix(origin.y, goal.y);
    }

    function move(start, dx, dy) {
        const pull = Math.hypot(dx, dy) / detachDistance;
        goal = Qt.point(clamp(start.x + dx, true, contentWidth, 0), clamp(start.y + dy, false, contentHeight, 0));
        if (!detached && pull > 1) {
            const at = dockPoint(), w = contentWidth + (dockHoriz ? 0 : stretch), h = contentHeight + (dockHoriz ? stretch : 0);
            origin = Qt.rect(at.x + (dockHoriz ? tug : dockSide === "right" ? -stretch : 0), at.y + (dockHoriz ? dockSide === "bottom" ? -stretch : 0 : tug), w, h);
            fx = origin.x;
            fy = origin.y;
            lift = 0;
            peel = 1;
            tug = stretch = 0;
            detached = true;
            lifting.restart();
        }
        if (detached)
            return place();
        const inward = dockSide === "top" ? dy : dockSide === "bottom" ? -dy : dockSide === "left" ? dx : -dx;
        tug = (dockHoriz ? dx : dy) * resistance;
        stretch = Math.max(0, inward) * resistance;
        peel = pull * pull;
    }

    function save(side, along) {
        docked = {
            side: side,
            along: along
        };
        saver.restart();
    }

    function flush() {
        saver.stop();
        if (!persistKey || !docked)
            return;
        const data = Object.assign({}, Mem.states.desktop.blobs.mobileData);
        data[persistKey] = docked;
        Mem.states.desktop.blobs.mobileData = data;
    }

    function nearestSide(x, y) {
        const p = blob.parent, m = p.margins;
        const gaps = {
            top: y - m.top,
            bottom: p.height - m.bottom - y - contentHeight,
            left: x - m.left,
            right: p.width - m.right - x - contentWidth
        };
        return (allowedSides.length ? allowedSides : [dockSide]).reduce((a, s) => gaps[s] < gaps[a] ? s : a);
    }

    function release(x, y) {
        dragging = false;
        tug = stretch = 0;
        if (!detached) {
            peel = 0;
            return;
        }
        const next = nearestSide(x, y);
        const flat = next === "top" || next === "bottom";
        save(next, Math.round(snapEnd(flat ? x : y, flat, flat ? contentWidth : contentHeight)));
        const to = dockPoint();
        toX.to = to.x;
        toY.to = to.y;
        settle.start();
    }

    onBlobChanged: Qt.callLater(attach)
    Component.onDestruction: if (saver.running)
        flush()

    property Timer saver: Timer {
        interval: 500
        onTriggered: root.flush()
    }

    onLiftChanged: place()

    property NumberAnimation lifting: NumberAnimation {
        target: root
        property: "lift"
        from: 0
        to: 1
        duration: 220
        easing.type: Easing.OutCubic
    }
    Behavior on peel {
        enabled: !root.dragging
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
    Behavior on tug {
        enabled: !root.dragging
        SAnim {}
    }
    Behavior on stretch {
        enabled: !root.dragging
        SAnim {}
    }

    property ParallelAnimation settle: ParallelAnimation {
        onFinished: {
            root.detached = false;
            root.peel = 0;
        }
        NumberAnimation {
            id: toX
            target: root
            property: "fx"
            duration: 280
            easing.type: Easing.OutBack
            easing.overshoot: 1
        }
        NumberAnimation {
            id: toY
            target: root
            property: "fy"
            duration: 280
            easing.type: Easing.OutBack
            easing.overshoot: 1
        }
    }

    property Component hoverCursor: HoverHandler {
        enabled: root.movable
        cursorShape: root.dragging ? Qt.ClosedHandCursor : root.hoverCursorShape
    }

    property Component mover: DragHandler {
        property point start
        property point last
        enabled: root.movable && !root.fullScreen && !root.resizing
        target: null
        onActiveChanged: {
            if (!active)
                return root.release(last.x, last.y);
            root.settle.stop();
            root.dragging = true;
            const at = root.detached ? Qt.point(root.fx, root.fy) : root.dockPoint();
            start = last = at;
        }
        onCentroidChanged: {
            if (!active)
                return;
            const dx = centroid.scenePosition.x - centroid.scenePressPosition.x, dy = centroid.scenePosition.y - centroid.scenePressPosition.y;
            last = Qt.point(root.clamp(start.x + dx, true, root.contentWidth, 0), root.clamp(start.y + dy, false, root.contentHeight, 0));
            root.move(start, dx, dy);
        }
    }

    component ResizeHandle: MouseArea {
        property var host
        property bool resizeH: false
        property bool resizeV: false
        property point start
        property point factor
        property size startSize
        preventStealing: true
        hoverEnabled: true

        Rectangle {
            readonly property bool corner: parent.resizeH && parent.resizeV
            anchors.centerIn: parent
            width: corner ? 8 : parent.resizeH ? 4 : 40
            height: corner ? 8 : parent.resizeV ? 4 : 40
            radius: 4
            color: "#80808080"
            opacity: parent.containsMouse || parent.pressed ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        function finish(save) {
            host.resizing = false;
            host.resizeEnded(save);
        }

        onPressed: m => {
            start = mapToGlobal(m.x, m.y);
            startSize = Qt.size(host.contentWidth, host.contentHeight);
            const centered = isNaN(host.along);
            factor = Qt.point((host.flipX ? -1 : 1) * (centered && host.dockHoriz ? 2 : 1), (host.flipY ? -1 : 1) * (centered && !host.dockHoriz ? 2 : 1));
            host.resizing = true;
            if (host.farEnd)
                host.save(host.dockSide, 1000000);
        }
        onPositionChanged: m => {
            if (!pressed)
                return;
            const p = mapToGlobal(m.x, m.y);
            const w = Math.max(host.minSize.width, Math.min(host.maxSize.width, startSize.width + (p.x - start.x) * factor.x));
            const h = Math.max(host.minSize.height, Math.min(host.maxSize.height, startSize.height + (p.y - start.y) * factor.y));
            host.resized(resizeH && host.resizableW ? w : 0, resizeV && host.resizableH ? h : 0);
        }
        onReleased: finish(true)
        onCanceled: finish(false)
        onDoubleClicked: host.resizeReset(resizeH && host.resizableW, resizeV && host.resizableH)
    }

    property Component handles: Component {
        Item {
            anchors.fill: parent
            z: 999

            ResizeHandle {
                host: root
                resizeH: true
                visible: root.resizableW
                width: 10
                height: parent.height - 20
                x: root.flipX ? 0 : parent.width - width
                y: root.flipY ? 20 : 0
                cursorShape: Qt.SizeHorCursor
            }
            ResizeHandle {
                host: root
                resizeV: true
                visible: root.resizableH
                width: parent.width - (root.resizableW ? 20 : 0)
                height: 10
                x: root.flipX && root.resizableW ? 20 : 0
                y: root.flipY ? 0 : parent.height - height
                cursorShape: Qt.SizeVerCursor
            }
            ResizeHandle {
                host: root
                resizeH: true
                resizeV: true
                visible: root.resizableW && root.resizableH
                width: 20
                height: 20
                x: root.flipX ? 0 : parent.width - width
                y: root.flipY ? 0 : parent.height - height
                cursorShape: root.flipX !== root.flipY ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor
            }
        }
    }
}
