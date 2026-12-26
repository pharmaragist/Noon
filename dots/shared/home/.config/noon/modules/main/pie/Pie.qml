import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.common.widgets
import qs.services
import "PieMath.js" as PieMath

Variants {
    model: MonitorsInfo.focused

    PanelWindow {
        id: root

        required property var modelData
        readonly property var pieState: Globals.main.pie
        property var activeMenu: null
        readonly property var rootItems: activeMenu?.items ?? []

        readonly property real innerR: Mem.options.pie?.appearance?.innerRadius ?? 54
        readonly property real outerR: Mem.options.pie?.appearance?.radius ?? 108
        readonly property real childInnerR: Mem.options.pie?.appearance?.childInnerRadius ?? 116
        readonly property real childOuterR: Mem.options.pie?.appearance?.childOuterRadius ?? 168
        readonly property real flarePx: Mem.options.pie?.appearance?.flarePx ?? 7

        property int hoveredIndex: -1
        property int openSubmenuIndex: -1
        property int _pendingSubmenuIndex: -1
        property int hoveredChildIndex: -1
        property real pieX: width / 2
        property real pieY: height / 2
        property bool positioned: false

        readonly property var openSubmenu: (openSubmenuIndex >= 0 && openSubmenuIndex < rootItems.length) ? rootItems[openSubmenuIndex] : null
        readonly property var childItems: openSubmenu?.children ?? []
        readonly property bool hasChildArc: openSubmenu !== null && childItems.length > 0

        screen: modelData
        visible: pieState.show
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "noon:pie"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        function clampPos(cx, cy) {
            const pad = childOuterR + flarePx + 16 + Exclusions.gap;
            const leftMin = (Exclusions.table?.left ?? 0) + pad;
            const rightMax = root.width - (Exclusions.table?.right ?? 0) - pad;
            const topMin = (Exclusions.table?.top ?? 0) + pad;
            const bottomMax = root.height - (Exclusions.table?.bottom ?? 0) - pad;
            pieX = Math.max(leftMin, Math.min(rightMax, cx));
            pieY = Math.max(topMin, Math.min(bottomMax, cy));
        }

        function lockAt(cx, cy) {
            clampPos(cx, cy);
            positioned = true;
            posFallback.stop();
        }

        function closeMenu() {
            pieState.show = false;
            positioned = false;
            posFallback.stop();
            submenuDwell.stop();
            openSubmenuIndex = -1;
            _pendingSubmenuIndex = -1;
            hoveredIndex = -1;
            hoveredChildIndex = -1;
        }

        Timer {
            id: submenuDwell
            interval: 110
            repeat: false
            onTriggered: {
                if (root.pieState.show && root._pendingSubmenuIndex === root.hoveredIndex)
                    root.openSubmenuIndex = root._pendingSubmenuIndex;
            }
        }

        function executeItem(item) {
            if (!item) return;
            if (item.actions?.length) PieWorkflowService.runWorkflow(item.actions);
            closeMenu();
        }

        function updateHover(mx, my) {
            const dx = mx - pieX;
            const dy = my - pieY;
            const dist = Math.hypot(dx, dy);
            const angle = Math.atan2(dy, dx);

            // Center dead-zone: deselect everything cleanly
            if (dist < innerR - 8) {
                hoveredIndex = -1;
                hoveredChildIndex = -1;
                openSubmenuIndex = -1;
                _pendingSubmenuIndex = -1;
                submenuDwell.stop();
                return;
            }

            // Inside parent ring: select parent wedge & open submenu after a calm 110ms dwell
            if (dist < childInnerR - 4) {
                hoveredChildIndex = -1;
                if (rootItems.length > 0) {
                    const idx = PieMath.parentSliceIndex(angle, rootItems.length);
                    hoveredIndex = idx;
                    if (rootItems[idx]?.type === "submenu") {
                        if (openSubmenuIndex !== idx && _pendingSubmenuIndex !== idx) {
                            _pendingSubmenuIndex = idx;
                            submenuDwell.restart();
                        }
                    } else {
                        _pendingSubmenuIndex = -1;
                        submenuDwell.stop();
                        openSubmenuIndex = -1;
                    }
                }
                return;
            }

            // Outer zone: if child arc is open, full-screen directional selection on child wedges
            if (hasChildArc) {
                hoveredChildIndex = PieMath.nearestChildIndex(angle, childItems.length, openSubmenuIndex, rootItems.length);
            } else if (rootItems.length > 0) {
                const idx = PieMath.parentSliceIndex(angle, rootItems.length);
                hoveredIndex = idx;
                if (rootItems[idx]?.type === "submenu")
                    openSubmenuIndex = idx;
            }
        }

        Timer {
            id: posFallback
            interval: 60
            repeat: false
            onTriggered: if (pieState.show && !root.positioned) root.lockAt(root.width / 2, root.height / 2)
        }

        Settings {
            requested: root.pieState.showSettings
            targetScreen: root.modelData
        }

        Connections {
            target: pieState
            function onShowChanged() {
                if (pieState.show) {
                    root.activeMenu = PieWorkflowService.getMenu(pieState.menuId);
                    PieWorkflowService.detectClipboardFile(() => {
                        if (pieState.show)
                            root.activeMenu = PieWorkflowService.getMenu(pieState.menuId);
                    });
                    root.openSubmenuIndex = -1;
                    root._pendingSubmenuIndex = -1;
                    root.hoveredIndex = -1;
                    root.hoveredChildIndex = -1;
                    root.positioned = false;
                    const mode = Mem.options.pie?.behavior?.positionMode ?? "cursor";
                    if (pieState.overrideX >= 0 && pieState.overrideY >= 0) {
                        root.lockAt(pieState.overrideX, pieState.overrideY);
                    } else if (mode === "center") {
                        root.lockAt(root.width / 2, root.height / 2);
                    } else if (mode === "fixed") {
                        root.lockAt(Mem.options.pie?.behavior?.fixedX ?? (root.width / 2), Mem.options.pie?.behavior?.fixedY ?? (root.height / 2));
                    } else {
                        posFallback.restart();
                    }
                    keyScope.forceActiveFocus();
                } else {
                    root.positioned = false;
                    posFallback.stop();
                    submenuDwell.stop();
                }
            }
            function onReleaseSeqChanged() {
                if (!pieState.show) return;
                if (root.hasChildArc && root.hoveredChildIndex >= 0) {
                    root.executeItem(root.childItems[root.hoveredChildIndex]);
                } else if (root.hoveredIndex >= 0 && root.rootItems[root.hoveredIndex]?.type !== "submenu") {
                    root.executeItem(root.rootItems[root.hoveredIndex]);
                } else {
                    root.closeMenu();
                }
            }
        }

        FocusScope {
            id: keyScope
            anchors.fill: parent
            focus: false
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) { root.closeMenu(); event.accepted = true; }
                else if (event.key === Qt.Key_Backspace) {
                    if (root.hasChildArc) { root.openSubmenuIndex = -1; root.hoveredChildIndex = -1; }
                    else root.closeMenu();
                    event.accepted = true;
                }
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    if (root.hasChildArc && root.hoveredChildIndex >= 0) root.executeItem(root.childItems[root.hoveredChildIndex]);
                    else if (root.hoveredIndex >= 0) {
                        const it = root.rootItems[root.hoveredIndex];
                        if (it?.type === "submenu") root.openSubmenuIndex = root.hoveredIndex;
                        else root.executeItem(it);
                    }
                    event.accepted = true;
                }
                else {
                    const ch = (event.text ?? "").toLowerCase();
                    if (ch.length === 1) {
                        const list = root.hasChildArc ? root.childItems : root.rootItems;
                        const idx = list.findIndex(i => String(i?.quickKey ?? "").toLowerCase() === ch);
                        if (idx >= 0) {
                            const it = list[idx];
                            if (!root.hasChildArc && it?.type === "submenu") root.openSubmenuIndex = idx;
                            else root.executeItem(it);
                            event.accepted = true;
                        }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: if (!root.positioned) root.lockAt(mouseX, mouseY)
            onPositionChanged: m => {
                if (!root.positioned) { root.lockAt(m.x, m.y); return; }
                root.updateHover(m.x, m.y);
            }
            onClicked: m => {
                if (m.button === Qt.RightButton) {
                    if (root.hasChildArc) { root.openSubmenuIndex = -1; root.hoveredChildIndex = -1; }
                    else root.closeMenu();
                    return;
                }
                root.updateHover(m.x, m.y);
                if (root.hasChildArc && root.hoveredChildIndex >= 0) root.executeItem(root.childItems[root.hoveredChildIndex]);
                else if (root.hoveredIndex >= 0 && root.rootItems[root.hoveredIndex]?.type !== "submenu") root.executeItem(root.rootItems[root.hoveredIndex]);
                else root.closeMenu();
            }
            onWheel: wheel => {
                const it = (root.hasChildArc && root.hoveredChildIndex >= 0)
                    ? root.childItems[root.hoveredChildIndex]
                    : (root.hoveredIndex >= 0 ? root.rootItems[root.hoveredIndex] : null);
                const actions = wheel.angleDelta.y > 0 ? it?.scrollUp : it?.scrollDown;
                if (actions?.length) {
                    PieWorkflowService.runWorkflow(actions);
                    wheel.accepted = true;
                }
            }
        }

        Item {
            id: stage
            x: root.pieX
            y: root.pieY
            visible: root.positioned
            scale: (pieState.show && root.positioned) ? 1.0 : 0.55
            opacity: (pieState.show && root.positioned) ? 1.0 : 0.0

            Behavior on scale {
                enabled: Mem.options.pie?.appearance?.animationsEnabled ?? true
                NumberAnimation {
                    duration: Animations.durations.expressiveFastSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.curves.expressiveFastSpatial
                }
            }
            Behavior on opacity {
                enabled: Mem.options.pie?.appearance?.animationsEnabled ?? true
                NumberAnimation {
                    duration: Animations.durations.expressiveEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Animations.curves.expressiveEffects
                }
            }

            Repeater {
                model: root.rootItems
                delegate: FlaredWedge {
                    required property var modelData
                    required property int index
                    rIn: root.innerR
                    rOut: root.outerR
                    centerAngle: PieMath.sliceCenter(index, root.rootItems.length)
                    spanAngle: PieMath.sliceSpan(root.rootItems.length)
                    active: root.openSubmenuIndex === index || (!root.hasChildArc && root.hoveredIndex === index)
                    icon: modelData?.icon ?? "bolt"
                    url: modelData?.url ?? ""
                    label: modelData?.label ?? ""
                    badgeText: modelData?.badgeText ?? ""
                }
            }

            Repeater {
                model: root.hasChildArc ? root.childItems : []
                delegate: FlaredWedge {
                    required property var modelData
                    required property int index
                    rIn: root.childInnerR
                    rOut: root.childOuterR
                    centerAngle: PieMath.childSliceCenter(index, root.childItems.length, root.openSubmenuIndex, root.rootItems.length)
                    spanAngle: PieMath.childSliceSpan(root.childItems.length)
                    active: root.hoveredChildIndex === index
                    icon: modelData?.icon ?? "bolt"
                    url: modelData?.url ?? ""
                    label: modelData?.label ?? ""
                    badgeText: modelData?.badgeText ?? ""
                    animateIn: true
                }
            }

            // Center label readout so you always see what the hovered icon does
            Rectangle {
                readonly property string activeLabel: {
                    if (root.hasChildArc && root.hoveredChildIndex >= 0)
                        return root.childItems[root.hoveredChildIndex]?.label ?? "";
                    if (root.hoveredIndex >= 0)
                        return root.rootItems[root.hoveredIndex]?.label ?? "";
                    return "";
                }
                visible: activeLabel.length > 0
                x: -width / 2
                y: -height / 2
                width: Math.min(root.innerR * 1.9, centerLbl.implicitWidth + 18)
                height: centerLbl.implicitHeight + 10
                radius: height / 2
                color: Colors.t(Colors.colLayer0, 0.92)

                StyledText {
                    id: centerLbl
                    anchors.centerIn: parent
                    width: parent.width - 14
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: parent.activeLabel
                    font.pixelSize: Fonts.sizes.small ?? 12
                    font.weight: Font.DemiBold
                    color: Colors.colOnLayer0
                }
            }
        }
    }
}
