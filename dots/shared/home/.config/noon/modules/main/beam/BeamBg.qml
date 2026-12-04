import QtQuick
import Quickshell

import qs.common
import qs.common.widgets

StyledWrappingRect {
    id: root

    readonly property Item currentItem: stack.currentItem
    readonly property real dragEased: dragCurve.valueAt(dragProgress)
    property int elevationValue: 0
    property real dragThreshold: 0.35
    property bool reveal: false
    property url contentSource: ""
    property url _lastContent: ""
    property real dragProgress: 0
    property bool dragging: false
    property bool _locked: false

    signal contentLoaded(var item)

    enableAnimations: !dragging
    color: Colors.colBackground
    resizeChild: true
    width: Math.max(0, stack.currentItem?.contentItem?.width ?? stack.currentItem?.implicitWidth ?? 0)
    height: Math.max(0, stack.currentItem?.contentItem?.height ?? stack.currentItem?.implicitHeight ?? 0)
    bouncy: false

    anchors {
        horizontalCenter: parent?.horizontalCenter
        bottom: parent?.bottom
        bottomMargin: dragging ? -height + (elevationValue + height) * dragEased : (reveal ? elevationValue : -height)
    }

    Behavior on anchors.bottomMargin {
        enabled: !root.dragging
        animation: root.getAnimation(this)
    }

    function ensureContent() {
        if (stack.depth > 0 || contentSource.toString() === "")
            return;
        _lastContent = contentSource;
        stack.push(contentSource);
    }

    function commit(show) {
        dragging = false;
        dragProgress = show ? 1 : 0;
        _locked = true;
        lockTimer.restart();
        idleTimer.stop();
        if (show)
            Globals.main.beam.reason = "default";
        Globals.main.beam.show = show;
    }

    function dragBy(amount) {
        if (_locked)
            return;
        ensureContent();
        clearDelay.stop();
        dragging = true;
        dragProgress = Math.max(0, Math.min(1, dragProgress + amount));
        if (!reveal && dragProgress >= dragThreshold)
            commit(true);
        else if (reveal && dragProgress <= 1 - dragThreshold)
            commit(false);
        else
            idleTimer.restart();
    }

    Component.onCompleted: {
        if (!Mem.options.sidebar.behavior.rememberTabIndex)
            Mem.states.sidebar.tabIndexCache = ({});
        dragProgress = reveal ? 1 : 0;
    }

    onRevealChanged: {
        if (!dragging)
            dragProgress = reveal ? 1 : 0;
        if (!reveal) {
            clearDelay.restart();
            return;
        }
        clearDelay.stop();
        ensureContent();
        if (stack.currentItem)
            contentLoaded(stack.currentItem);
    }

    onContentSourceChanged: {
        if (contentSource.toString() === "" || contentSource === _lastContent)
            return;
        _lastContent = contentSource;
        if (stack.currentItem)
            stack.replace(contentSource);
        else
            stack.push(contentSource);
    }

    resources: [
        EasingCurve {
            id: dragCurve
            curve.type: Easing.OutCubic
        },
        Timer {
            id: clearDelay
            interval: root.animationDuration + 100
            onTriggered: if (!root.reveal) {
                stack.clear();
                Globals.main.beam.reason = "default";
            }
        },
        Timer {
            id: idleTimer
            interval: 150
            onTriggered: {
                root.dragging = false;
                root.dragProgress = root.reveal ? 1 : 0;
                if (!root.reveal)
                    clearDelay.restart();
            }
        },
        Timer {
            id: lockTimer
            interval: 250
            onTriggered: root._locked = false
        }
    ]

    StyledStackView {
        id: stack
        opacity: root.dragging ? root.dragEased : (root.reveal ? 1 : 0)
        pushEnter: null
        pushExit: null
        popEnter: null
        popExit: null
        replaceEnter: null
        replaceExit: null

        Behavior on opacity {
            enabled: !root.dragging
            NumberAnimation {
                duration: root.animationDuration
            }
        }

        onCurrentItemChanged: if (currentItem)
            root.contentLoaded(currentItem)
    }
}
