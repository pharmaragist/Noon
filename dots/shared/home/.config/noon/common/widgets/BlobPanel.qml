import QtQuick
import Quickshell
import qs.common
import qs.data
import qs.services

QtObject {
    id: root
    property color color: Colors.colLayer0
    property string name: ""
    property bool active: false
    property int closeDelay: 0
    property string side: "right"
    property string morphGroup: ""
    property real pos: NaN
    property real length: 200
    property real depth: 100
    property var targetScreen: MonitorsInfo?.focused ?? null
    property bool dismissOnOutside: false
    property bool focusable: false
    property var focusItem: null
    property bool toggleOnStrip: false
    property bool fill: true
    property int alignment: 0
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
    readonly property var _G: Globals.common.states
    readonly property string _panelKey: name || toString()
    readonly property bool horiz: side === "top" || side === "bottom"
    readonly property bool isOpen: !!blob && !!blob.open && (!morphGroup || ownsSlot())
    readonly property bool focusActive: focusable && isOpen
    readonly property bool focusReady: focusActive && (blob?.e ?? 0) > 0
    readonly property bool shown: !!blob && !!(blob.open || blob.e > 0) && (!morphGroup || ownsSlot())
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

    function slotKey() {
        const scr = panel?.screen?.name ?? "default";
        return scr + ":" + side + ":" + morphGroup;
    }

    function getSlot() {
        if (!panel || !morphGroup)
            return null;
        return Exclusions._sharedBlobs[slotKey()] ?? null;
    }

    function ensureSlot() {
        if (!panel || !morphGroup)
            return null;
        const key = slotKey();
        if (!Exclusions._sharedBlobs[key]) {
            const b = panel.addBlob({
                side: side,
                toggleOnStrip: toggleOnStrip
            });
            const h = hoverComp.createObject(b.hit);
            Exclusions._sharedBlobs[key] = {
                blob: b,
                hover: h,
                owner: null
            };
        }
        return Exclusions._sharedBlobs[key];
    }

    function ownsSlot() {
        const slot = getSlot();
        return !!slot && slot.owner === root;
    }

    function alignedPos(span, len, horizontal, fallback) {
        const a = root.alignment;
        if (a & (horizontal ? Qt.AlignLeft : Qt.AlignTop))
            return 0;
        if (a & (horizontal ? Qt.AlignRight : Qt.AlignBottom))
            return Math.round(span - len);
        if (a & (horizontal ? Qt.AlignHCenter : Qt.AlignVCenter))
            return Math.round((span - len) / 2);
        return fallback;
    }

    function bindBlobToRoot(b) {
        b.length = Qt.binding(() => Math.round(root.length));
        b.depth = Qt.binding(() => Math.round(root.depth));
        b.dismissOnOutside = Qt.binding(() => root.dismissOnOutside);
        b.focusable = Qt.binding(() => root.focusable);
        b.style = Qt.binding(() => root.style);
        b.dimAround = Qt.binding(() => root.dimAround);
        b.gap = Qt.binding(() => root.gap);
        b.snap = Qt.binding(() => root.snap);
        b.color = Qt.binding(() => root.color);
        b.pos = Qt.binding(() => {
            if (!root.panel)
                return 0;
            const span = root.horiz ? root.panel.width : root.panel.height;
            return root.alignedPos(span, b.length, root.horiz, Math.round(isNaN(root.pos) ? (span - b.length) / 2 : root.pos));
        });
    }

    onAlignmentChanged: if (blob && content && content.parent === blob.area) _applyContentLayout()
    onFillChanged: if (blob && content && content.parent === blob.area) _applyContentLayout()

    function _clearContentAnchors() {
        if (!content)
            return;
        content.anchors.fill = undefined;
        content.anchors.centerIn = undefined;
        content.anchors.left = undefined;
        content.anchors.right = undefined;
        content.anchors.top = undefined;
        content.anchors.bottom = undefined;
        content.anchors.horizontalCenter = undefined;
        content.anchors.verticalCenter = undefined;
    }

    function _applyContentLayout() {
        if (!content || !blob)
            return;
        _clearContentAnchors();
        if (fill) {
            content.anchors.fill = blob.area;
            return;
        }
        const h = alignment & Qt.AlignHorizontal_Mask;
        const v = alignment & Qt.AlignVertical_Mask;

        if (h === Qt.AlignLeft)
            content.anchors.left = blob.area.left;
        else if (h === Qt.AlignRight)
            content.anchors.right = blob.area.right;
        else
            content.anchors.horizontalCenter = blob.area.horizontalCenter;

        if (v === Qt.AlignTop)
            content.anchors.top = blob.area.top;
        else if (v === Qt.AlignBottom)
            content.anchors.bottom = blob.area.bottom;
        else
            content.anchors.verticalCenter = blob.area.verticalCenter;
    }

    function open() {
        if (!panel || !content)
            return;

        if (morphGroup) {
            const slot = ensureSlot();
            if (!slot)
                return;
            if (slot.owner && slot.owner !== root) {
                const prev = slot.owner;
                prev.closeTimer.stop();
                prev.hovered = false;
                prev.releaseContent();
                prev.blob = null;
                prev.blobHover = null;
            }
            slot.owner = root;
            blob = slot.blob;
            blobHover = slot.hover;
            slot.hover.targetOwner = root;
            hovered = slot.hover.hovered;
            bindBlobToRoot(blob);
            content.parent = blob.area;
            _applyContentLayout();
            blob.open = true;
            return;
        }

        if (!blob) {
            blob = panel.addBlob({
                side: side,
                toggleOnStrip: toggleOnStrip
            });
            bindBlobToRoot(blob);
            content.parent = blob.area;
            _applyContentLayout();
            blobHover = hoverComp.createObject(blob.hit, {
                targetOwner: root
            });
        }
        blob.open = true;
    }

    function close() {
        if (morphGroup && !ownsSlot())
            return;
        if (blob)
            blob.open = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function releaseContent() {
        if (!content)
            return;
        _clearContentAnchors();
        content.parent = null;
    }

    function teardown() {
        closeTimer.stop();
        hovered = false;
        if (morphGroup) {
            if (!ownsSlot())
                return;
            const slot = getSlot();
            releaseContent();
            if (slot.hover)
                slot.hover.targetOwner = null;
            slot.owner = null;
            blob = null;
            blobHover = null;
            return;
        }
        blobHover?.destroy();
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

    function captureFocus() {
        Qt.callLater(() => {
            if (!root.focusReady)
                return;
            (root.focusItem ?? root.content)?.forceActiveFocus();
        });
    }

    onFocusActiveChanged: {
        let next = Object.assign({}, _G.panelData);
        if (focusActive) {
            for (const key of Object.keys(next))
                next[key] = false;
            next[_panelKey] = true;
            _G.panelData = next;
            if (focusReady)
                captureFocus();
        } else {
            const target = focusItem ?? content;
            if (target)
                target.focus = false;
            if (next[_panelKey]) {
                next[_panelKey] = false;
                _G.panelData = next;
            }
        }
    }
    onFocusReadyChanged: if (focusReady)
        captureFocus()
    onFocusItemChanged: if (focusReady)
        captureFocus()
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
    onContentChanged: if (active && (!blob || (morphGroup && !ownsSlot())))
        open()
    onPanelChanged: if (active && !blob)
        open()
    onTargetScreenChanged: reset()
    onSideChanged: reset()
    Component.onCompleted: if (active)
        open()
    Component.onDestruction: {
        if (_G.panelData[_panelKey]) {
            let next = Object.assign({}, _G.panelData);
            next[_panelKey] = false;
            _G.panelData = next;
        }
        if (morphGroup) {
            if (!ownsSlot())
                return;
            const slot = getSlot();
            releaseContent();
            slot.hover.targetOwner = null;
            slot.owner = null;
            slot.blob.open = false;
            return;
        }
        blobHover?.destroy();
        blobHover = null;
        if (!blob)
            return;
        blob.length = blob.length;
        blob.depth = blob.depth;
        blob.pos = blob.pos;
        blob.dismissOnOutside = false;
        blob.focusable = false;
        blob.destroyOnClose = true;
        blob.open = false;
    }

    readonly property Component hoverComp: HoverHandler {
        property var targetOwner: null
        onHoveredChanged: {
            if (targetOwner)
                targetOwner.hovered = hovered;
        }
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

    property Connections panelDataWatch: Connections {
        target: root._G
        function onPanelDataChanged() {
            if (root.focusActive && root._G.panelData[root._panelKey] === false) {
                root.dismissed();
                if (root.focusActive)
                    root.close();
            }
        }
    }

    property Connections blobWatch: Connections {
        target: root.blob ?? null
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
