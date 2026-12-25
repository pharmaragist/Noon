import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.data
import qs.services
import qs.common.widgets
import qs.common.utils

Item {
    id: root
    anchors.fill: parent

    readonly property var clock: Mem.states.desktop.clock
    readonly property string fontFamily: Mem.options.desktop.clock.font
    readonly property real pad: Padding.massive
    readonly property real dockMargin: Padding.large
    readonly property real overlap: 0.3
    readonly property real gap: 0.02
    readonly property real minScale: 0.2
    readonly property real maxScale: 8
    readonly property real minStretch: 0.3
    readonly property real maxStretch: 2.8

    property var targetScreen: MonitorsInfo.focused
    property bool editMode: false
    property real previewScale: -1
    property real previewStretchX: -1
    property real previewStretchY: -1
    property real dragX: -1
    property real dragY: -1
    property real sScale: 1
    property real sSX: 1
    property real sSY: 1
    property real sCW: 1
    property real sCH: 1

    readonly property bool docked: clock.docked ?? true
    readonly property bool horizontal: clock.horizontal ?? false
    readonly property string digits: String(DateTimeService.hour).padStart(2, "0") + String(DateTimeService.minute).padStart(2, "0")

    readonly property real digitWidth: probe.implicitWidth > 0 ? probe.implicitWidth : probe.implicitHeight / 3
    readonly property real colonWidth: probeColon.implicitWidth > 0 ? probeColon.implicitWidth : digitWidth / 2
    readonly property real unitW: (horizontal ? digitWidth * 4 + colonWidth + 400 * gap : digitWidth * 2) || 1
    readonly property real unitH: (horizontal ? probe.implicitHeight : probe.implicitHeight * 2 - 100 * overlap) || 1
    readonly property real aspect: unitW > 0 && unitH > 0 ? unitW / unitH : 0
    readonly property real availW: width - pad * 2
    readonly property real availH: height - pad * 2

    readonly property real liveScale: previewScale > 0 ? previewScale : (clock?.scale || 1)
    readonly property real liveStretchX: clamp(previewStretchX > 0 ? previewStretchX : (clock.stretchX ?? 1), minStretch, stretchLimit(availW, unitW))
    readonly property real liveStretchY: clamp(previewStretchY > 0 ? previewStretchY : (clock.stretchY ?? 1), minStretch, stretchLimit(availH, unitH))
    readonly property real baseScale: Math.max(1e-6, clock?.scale || 1)
    readonly property real scaleX: liveScale / baseScale * liveStretchX
    readonly property real scaleY: liveScale / baseScale * liveStretchY

    readonly property bool dragging: dragX >= 0
    readonly property bool busy: dragging || previewScale > 0 || previewStretchX > 0 || previewStretchY > 0
    readonly property real insetLeft: edgeInset("left")
    readonly property real insetRight: edgeInset("right")
    readonly property real insetTop: edgeInset("top")
    readonly property real insetBottom: edgeInset("bottom")
    readonly property real maxFrameX: Math.max(0, width - frame.width)
    readonly property real maxFrameY: Math.max(0, height - frame.height)
    readonly property real dockX: clamp(insetLeft + dockMargin, 0, Math.max(0, width - insetRight - dockMargin - frame.width))
    readonly property real dockY: clamp(height - insetBottom - dockMargin - frame.height, Math.min(insetTop + dockMargin, maxFrameY), maxFrameY)
    readonly property real restX: docked ? dockX : clamp(width * (clock.x ?? 0), 0, maxFrameX)
    readonly property real restY: docked ? dockY : clamp(height * (clock.y ?? 0), 0, maxFrameY)

    Connections {
        target: root.clock

        function onFitXChanged() {
            fitTimer.restart();
        }
        function onFitYChanged() {
            fitTimer.restart();
        }
        function onFitWChanged() {
            fitTimer.restart();
        }
        function onFitHChanged() {
            fitTimer.restart();
        }
    }

    Timer {
        id: fitTimer

        interval: 50
        onTriggered: root.applyFit()
    }

    onAspectChanged: {
        Globals.clockAspect = aspect;
        applyFit();
    }
    onWidthChanged: applyFit()
    onHeightChanged: applyFit()
    Component.onCompleted: applyFit()

    function clamp(v, lo, hi) {
        return Math.max(lo, Math.min(v, hi));
    }

    function edgeInset(side) {
        const base = Sizes.frameThickness ?? 0;
        const bar = BarData.position === side ? (BarData.currentBarExclusiveSize ?? 0) : 0;
        const reserved = Exclusions.table?.[side] ?? 0;
        return base + bar + reserved;
    }

    function stretchLimit(avail, unit) {
        return Math.max(minStretch, Math.min(maxStretch, avail / (unit * liveScale)));
    }

    function applyFit() {
        if (clock.fitW == null || clock.fitH == null || width <= 0 || height <= 0)
            return;
        const key = [clock.fitX, clock.fitY, clock.fitW, clock.fitH].join();
        if (key === clock.fitDone)
            return;
        if (!(aspect > 0.2 && aspect < 5) || clock.fitW <= 0 || clock.fitH <= 0)
            return;
        const fitAspect = (clock.fitW * width) / (clock.fitH * height);
        const fitWidth = fitAspect > 0.2 && fitAspect < 5 ? clock.fitW : clock.fitH * height * aspect / width;
        const s = clamp(Math.min(fitWidth * width / unitW, clock.fitH * height / unitH), minScale, maxScale);
        const fw = unitW * s + pad * 2;
        const fh = unitH * s + pad * 2;
        clock.scale = s;
        clock.stretchX = 1;
        clock.stretchY = 1;
        clock.x = clamp((clock.fitX + fitWidth / 2) * width - fw / 2, 0, Math.max(0, width - fw)) / width;
        clock.y = clamp((clock.fitY + clock.fitH / 2) * height - fh / 2, 0, Math.max(0, height - fh)) / height;
        clock.placed = true;
        clock.docked = false;
        clock.fitDone = key;
    }

    function touch() {
        editTimer.restart();
    }

    function savePosition(px, py) {
        if (width <= 0 || height <= 0)
            return;
        clock.x = px / width;
        clock.y = py / height;
        clock.placed = true;
    }

    function setDocked(v) {
        if (!v && !clock.placed)
            savePosition(frame.x, frame.y);
        clock.docked = v;
    }

    function beginResize() {
        sScale = liveScale;
        sSX = liveStretchX;
        sSY = liveStretchY;
        sCW = frame.width - pad * 2;
        sCH = frame.height - pad * 2;
    }

    function commitResize() {
        if (previewScale > 0)
            clock.scale = previewScale;
        if (previewStretchX > 0)
            clock.stretchX = previewStretchX;
        if (previewStretchY > 0)
            clock.stretchY = previewStretchY;
        previewScale = previewStretchX = previewStretchY = -1;
    }

    function resetAll() {
        clock.scale = 1;
        clock.stretchX = 1;
        clock.stretchY = 1;
        clock.docked = false;
    }

    Timer {
        id: editTimer

        interval: 5000
        running: root.editMode && !root.busy && !clockSettings.requested
        onTriggered: root.editMode = false
    }

    StyledText {
        id: probe

        visible: false
        text: "0"
        font.pixelSize: 100
        font.family: root.fontFamily
    }

    StyledText {
        id: probeColon

        visible: false
        text: ":"
        font.pixelSize: 100
        font.family: root.fontFamily
    }

    component Grip: Rectangle {
        id: grip

        property alias cursorShape: area.cursorShape
        property bool active: false

        signal started
        signal moved(real dx, real dy)
        signal finished
        signal reset

        visible: root.editMode
        scale: active ? 1.15 : area.containsMouse ? 1.08 : 1
        color: active ? Colors.colPrimary : area.containsMouse ? Colors.colPrimaryHover : Colors.colPrimaryContainer
        border.width: 2
        border.color: Colors.colPrimary

        Behavior on scale {
            SAnim {}
        }

        Behavior on color {
            CAnim {}
        }

        MouseArea {
            id: area

            property point origin

            anchors.fill: parent
            anchors.margins: -8
            hoverEnabled: true
            preventStealing: true

            onPressed: m => {
                origin = mapToGlobal(m.x, m.y);
                grip.active = true;
                grip.started();
            }
            onPositionChanged: m => {
                if (!pressed)
                    return;
                const p = mapToGlobal(m.x, m.y);
                grip.moved(p.x - origin.x, p.y - origin.y);
            }
            onReleased: {
                grip.active = false;
                grip.finished();
            }
            onCanceled: {
                grip.active = false;
                grip.finished();
            }
            onDoubleClicked: grip.reset()
        }
    }

    Rectangle {
        id: frame

        x: root.dragging ? root.dragX : root.restX
        y: root.dragging ? root.dragY : root.restY
        width: grid.implicitWidth * root.scaleX + root.pad * 2
        height: grid.implicitHeight * root.scaleY + root.pad * 2
        color: root.editMode ? Qt.alpha(Colors.colPrimaryContainer, 0.18) : "transparent"
        border.color: root.editMode ? Colors.colPrimary : "transparent"
        border.width: 2
        radius: Rounding.massive

        Behavior on color {
            CAnim {}
        }

        Behavior on border.color {
            CAnim {}
        }

        Behavior on x {
            enabled: !root.dragging
            SAnim {}
        }

        Behavior on y {
            enabled: !root.dragging
            SAnim {}
        }

        MouseArea {
            id: dragArea

            property bool grabbing: false
            property point grab

            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: !root.editMode || root.docked ? Qt.ArrowCursor : (grabbing ? Qt.ClosedHandCursor : Qt.OpenHandCursor)

            onPressed: m => {
                root.touch();
                if (m.button !== Qt.LeftButton || !root.editMode || root.docked)
                    return;
                const p = mapToItem(root, m.x, m.y);
                grab = Qt.point(p.x - frame.x, p.y - frame.y);
                grabbing = true;
            }
            onPositionChanged: m => {
                if (!grabbing)
                    return;
                const p = mapToItem(root, m.x, m.y);
                root.dragX = root.clamp(p.x - grab.x, 0, root.maxFrameX);
                root.dragY = root.clamp(p.y - grab.y, 0, root.maxFrameY);
            }
            onReleased: finishDrag()
            onCanceled: finishDrag()
            onClicked: m => {
                if (m.button === Qt.RightButton)
                    clockSettings.requested = !clockSettings.requested;
            }
            onDoubleClicked: m => {
                if (m.button === Qt.LeftButton) {
                    clockSettings.requested = false;
                    root.editMode = !root.editMode;
                }
            }

            function finishDrag() {
                if (grabbing && root.dragging)
                    root.savePosition(root.dragX, root.dragY);
                grabbing = false;
                root.dragX = -1;
                root.dragY = -1;
            }
        }

        GridLayout {
            id: grid

            readonly property real px: 100 * (root.clock?.scale || 1)

            x: root.pad
            y: root.pad
            columns: root.horizontal ? 5 : 2
            rowSpacing: -px * root.overlap
            columnSpacing: root.horizontal ? px * root.gap : 0
            transform: Scale {
                xScale: root.scaleX
                yScale: root.scaleY
            }

            Repeater {
                model: 5

                StyledText {
                    required property int index
                    readonly property int slot: index > 2 ? index - 1 : index

                    visible: index !== 2 || root.horizontal
                    text: index === 2 ? ":" : root.digits[slot]
                    renderType: Text.CurveRendering
                    font.pixelSize: grid.px
                    font.family: root.fontFamily
                    color: index === 2 ? Colors.colOnBackground : ((Math.floor(slot / 2) + slot) % 2 === 0 ? Colors.colPrimary : Colors.colSecondaryContainer)
                }
            }
        }

        Grip {
            width: 8
            height: 32
            radius: Rounding.full
            cursorShape: Qt.SizeHorCursor
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: parent.right

            onStarted: {
                root.beginResize();
                root.previewStretchX = root.sSX;
            }
            onMoved: dx => root.previewStretchX = root.clamp(root.sSX * (root.sCW + dx) / root.sCW, root.minStretch, root.stretchLimit(root.availW, root.unitW))
            onFinished: root.commitResize()
            onReset: {
                root.clock.stretchX = 1;
                root.touch();
            }
        }

        Grip {
            width: 32
            height: 8
            radius: Rounding.full
            cursorShape: Qt.SizeVerCursor
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.bottom

            onStarted: {
                root.beginResize();
                root.previewStretchY = root.sSY;
            }
            onMoved: (dx, dy) => root.previewStretchY = root.clamp(root.sSY * (root.sCH + dy) / root.sCH, root.minStretch, root.stretchLimit(root.availH, root.unitH))
            onFinished: root.commitResize()
            onReset: {
                root.clock.stretchY = 1;
                root.touch();
            }
        }

        Grip {
            width: 18
            height: 18
            radius: Rounding.full
            cursorShape: Qt.SizeFDiagCursor
            anchors.horizontalCenter: parent.right
            anchors.verticalCenter: parent.bottom

            onStarted: {
                root.beginResize();
                root.previewScale = root.sScale;
            }
            onMoved: dx => {
                const limit = Math.min(root.maxScale, root.availW / (root.unitW * root.sSX), root.availH / (root.unitH * root.sSY));
                root.previewScale = root.clamp(root.sScale * (root.sCW + dx) / root.sCW, root.minScale, Math.max(limit, root.minScale));
            }
            onFinished: root.commitResize()
        }
    }

    LayerClockSettings {
        id: clockSettings
        targetScreen: root.targetScreen
        editMode: root.editMode
        suppressed: root.busy
        onDockToggled: docked => root.setDocked(docked)
        onEditModeToggled: enabled => {
            root.editMode = enabled;
            if (enabled) {
                clockSettings.requested = false;
                root.touch();
            }
        }
        onResetRequested: root.resetAll()
    }
}
