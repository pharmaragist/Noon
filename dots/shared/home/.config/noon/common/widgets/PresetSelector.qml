import QtQuick.Layouts
import QtQuick
import QtQuick.Controls

import qs.data
import qs.common
import qs.common.widgets
import qs.services

Item {
    id: root
    anchors.fill: parent
    implicitHeight: mainLayout.implicitHeight

    function resolvePresetValues(preset, visited) {
        if (!preset)
            return ({});
        const seen = visited ?? new Set();
        if (preset.name) {
            if (seen.has(preset.name))
                return ({});
            seen.add(preset.name);
        }
        const parentInfo = preset.extend ? root.appearancePresets.find(i => i.name === preset.extend) : null;
        return Object.assign({}, parentInfo ? resolvePresetValues(parentInfo, seen) : null, preset.values);
    }

    function resolveTarget(path) {
        const parts = path.split(".");
        const roots = {
            Mem: Mem,
            BarData: BarData
        };
        let obj = roots[parts[0]];
        for (let i = 1; i < parts.length && obj !== undefined && obj !== null; i++)
            obj = obj[parts[i]];
        return obj;
    }

    function applyPreset(name) {
        reconciler.cancel();

        if (!name || !Mem.ready)
            return;

        const baseInfo = root.appearancePresets.find(i => i.name === name);
        if (!baseInfo)
            return;

        const entries = Object.entries(root.resolvePresetValues(baseInfo)).filter(([k, v]) => v !== undefined && k.lastIndexOf(".") !== -1).sort(([a], [b]) => {
            const aPreset = a.endsWith(".preset") ? 0 : 1;
            const bPreset = b.endsWith(".preset") ? 0 : 1;
            if (aPreset !== bPreset)
                return aPreset - bPreset;
            return a.split(".").length - b.split(".").length;
        });

        reconciler.begin(entries);
    }

    function selectIndex(idx, immediate) {
        if (!Mem.ready || idx < 0 || idx >= root.appearancePresets.length)
            return;

        if (presetList.currentIndex !== idx)
            presetList.currentIndex = idx;

        const name = root.appearancePresets[idx]?.name;
        if (!name || name === Mem.options.appearance.preset) {
            applyTimer.stop();
            applyTimer.pendingPreset = "";
            return;
        }

        if (immediate) {
            applyTimer.stop();
            applyTimer.pendingPreset = "";
            Mem.options.appearance.preset = name;
        } else {
            applyTimer.pendingPreset = name;
            applyTimer.restart();
        }
    }

    function stepPreset(delta) {
        const target = presetList.currentIndex + delta;
        if (target >= 0 && target < root.appearancePresets.length)
            root.selectIndex(target, false);
    }

    Timer {
        id: applyTimer
        property string pendingPreset: ""
        interval: 400
        repeat: false
        onTriggered: {
            const name = pendingPreset;
            pendingPreset = "";
            if (!Mem.ready || !name || name === Mem.options.appearance.preset)
                return;
            if (root.appearancePresets.some(i => i?.name === name))
                Mem.options.appearance.preset = name;
        }
    }

    Timer {
        id: reconciler
        property var desired: []
        property var queue: []
        property int pass: 0
        readonly property int maxPasses: 3
        readonly property int stepMs: 35
        readonly property int verifyMs: 120
        property bool verifying: false

        repeat: false

        function cancel() {
            stop();
            desired = [];
            queue = [];
            pass = 0;
            verifying = false;
        }

        function begin(entries) {
            desired = entries;
            pass = 1;
            queue = entries.slice();
            verifying = false;
            step();
        }

        function resolveEntry(keyString) {
            const lastDot = keyString.lastIndexOf(".");
            const target = root.resolveTarget(keyString.slice(0, lastDot));
            if (target === undefined || target === null)
                return null;
            return {
                target: target,
                prop: keyString.slice(lastDot + 1)
            };
        }

        function step() {
            if (!Mem.ready) {
                cancel();
                return;
            }
            while (queue.length > 0) {
                const [keyString, value] = queue.shift();
                const ref = resolveEntry(keyString);
                if (!ref || ref.target[ref.prop] === value)
                    continue;
                ref.target[ref.prop] = value;
                interval = stepMs;
                start();
                return;
            }
            if (pass < maxPasses) {
                verifying = true;
                interval = verifyMs;
                start();
            } else {
                cancel();
            }
        }

        function verify() {
            if (!Mem.ready) {
                cancel();
                return;
            }
            const drifted = desired.filter(([k, v]) => {
                const ref = resolveEntry(k);
                return ref && ref.target[ref.prop] !== v;
            });
            if (drifted.length === 0) {
                cancel();
                return;
            }
            pass++;
            verifying = false;
            queue = drifted;
            step();
        }

        onTriggered: verifying ? verify() : step()
    }

    Connections {
        target: Mem
        function onReadyChanged() {
            if (Mem.ready)
                presetList.syncIndex();
        }
    }

    Connections {
        enabled: Mem.ready
        target: Mem.options.appearance

        function onPresetChanged() {
            presetList.syncIndex();
            root.applyPreset(Mem.options.appearance.preset);
        }
    }

    readonly property var appearancePresets: Mem.options.desktop.presets

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.topMargin: Padding.huge
            Layout.preferredHeight: 150
            Layout.fillWidth: true

            ListView {
                id: presetList
                anchors.fill: parent
                anchors.leftMargin: prevBtn.width + Padding.massive
                anchors.rightMargin: nextBtn.width + Padding.massive

                property bool userDragged: false

                orientation: ListView.Horizontal
                spacing: Padding.massive
                preferredHighlightBegin: (width - 148) / 2
                preferredHighlightEnd: (width + 148) / 2
                highlightRangeMode: ListView.StrictlyEnforceRange
                snapMode: ListView.SnapToItem
                clip: true
                model: root.appearancePresets

                Component.onCompleted: syncIndex()
                onModelChanged: syncIndex()
                onDraggingChanged: {
                    if (dragging)
                        userDragged = true;
                }
                onMovementEnded: {
                    const wasDragged = userDragged;
                    userDragged = false;
                    if (width <= 0 || height <= 0)
                        return;
                    const idx = indexAt(contentX + width / 2, height / 2);
                    if (idx < 0 || idx >= count)
                        return;
                    if (wasDragged || idx !== currentIndex)
                        root.selectIndex(idx, false);
                }

                function syncIndex() {
                    applyTimer.stop();
                    applyTimer.pendingPreset = "";
                    if (!presetList.model || presetList.count === 0)
                        return;
                    const idx = presetList.model.findIndex(i => i?.name === Mem.options.appearance.preset);
                    if (idx >= 0 && idx < presetList.count && presetList.currentIndex !== idx)
                        presetList.currentIndex = idx;
                }

                delegate: Item {
                    id: delegateItem
                    required property var modelData
                    required property int index

                    readonly property bool isCurrent: modelData?.name === Mem.options.appearance.preset
                    readonly property bool isCentered: ListView.isCurrentItem

                    width: 148
                    height: presetList.height
                    z: isCentered ? 2 : (mouseArea.containsMouse ? 1 : 0)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 10

                        PresetItem {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 148
                            implicitHeight: 92
                            modelData: delegateItem.modelData
                            isCurrent: delegateItem.isCurrent
                            scale: mouseArea.containsPress && delegateItem.isCentered ? 0.92 : (mouseArea.containsMouse || delegateItem.isCentered ? 1.08 : 0.94)
                            opacity: delegateItem.isCentered || mouseArea.containsMouse ? 1.0 : 0.7

                            Behavior on scale {
                                Anim {}
                            }
                            Behavior on opacity {
                                Anim {}
                            }
                        }

                        StyledRect {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: delegateItem.isCurrent ? 22 : 0
                            implicitHeight: 4
                            radius: 2
                            color: Colors.colSecondary
                            opacity: delegateItem.isCurrent ? 1 : 0
                        }
                    }

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.selectIndex(delegateItem.index, delegateItem.isCentered)
                    }
                }
            }

            Rectangle {
                anchors {
                    left: parent.left
                    top: parent.top
                    bottom: parent.bottom
                }
                width: parent.width * 0.2
                z: 10
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: Colors.colLayer3
                    }
                    GradientStop {
                        position: 1
                        color: Colors.methods.transparentize(Colors.colLayer3)
                    }
                }
            }

            Rectangle {
                anchors {
                    right: parent.right
                    top: parent.top
                    bottom: parent.bottom
                }
                width: parent.width * 0.2
                z: 10
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0
                        color: Colors.methods.transparentize(Colors.colLayer3)
                    }
                    GradientStop {
                        position: 1
                        color: Colors.colLayer3
                    }
                }
            }

            Symbol {
                id: prevBtn
                readonly property bool canStep: presetList.currentIndex > 0
                icon: "chevron_left"
                iconSize: 24
                color: Colors.colOnSurfaceVariant
                opacity: canStep ? 1.0 : 0.35
                z: 20
                anchors {
                    left: parent.left
                    leftMargin: Padding.huge
                    verticalCenter: parent.verticalCenter
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: prevBtn.canStep
                    onClicked: root.stepPreset(-1)
                }
            }

            Symbol {
                id: nextBtn
                readonly property bool canStep: presetList.currentIndex < root.appearancePresets.length - 1
                icon: "chevron_right"
                iconSize: 24
                color: Colors.colOnSurfaceVariant
                opacity: canStep ? 1.0 : 0.35
                z: 20
                anchors {
                    right: parent.right
                    rightMargin: Padding.huge
                    verticalCenter: parent.verticalCenter
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: nextBtn.canStep
                    onClicked: root.stepPreset(1)
                }
            }
        }

        ColumnLayout {
            id: infoCol
            readonly property var activePreset: (presetList.currentIndex >= 0 && presetList.currentIndex < root.appearancePresets.length) ? root.appearancePresets[presetList.currentIndex] : null
            readonly property var activeValues: root.resolvePresetValues(activePreset)

            Layout.fillWidth: true
            Layout.leftMargin: Padding.massive
            Layout.rightMargin: Padding.massive
            Layout.bottomMargin: Padding.normal
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    text: infoCol.activePreset?.name ?? ""
                    Layout.fillWidth: true
                    color: Colors.colOnSurfaceVariant
                    font: Fonts.request("banner", "large")
                }

                StyledText {
                    text: `${infoCol.activeValues["Mem.wm.animation_style"] ?? "snappy"} · gaps ${infoCol.activeValues["Mem.wm.gaps_out"] ?? 0}`
                    color: Colors.colOutline
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: infoCol.activePreset?.description ?? ""
                visible: text.length > 0
                wrapMode: Text.WordWrap
                color: Colors.colOnSurfaceVariant
                opacity: 0.75
            }
        }
    }

    component PresetItem: Rectangle {
        id: previewRoot
        required property var modelData
        property bool isCurrent: false

        readonly property var values: root.resolvePresetValues(modelData)
        readonly property bool enableFrame: values["Mem.options.desktop.enableFrame"] ?? false
        readonly property bool overlayCorners: values["Mem.options.desktop.screenCorners"] === "Overlay"
        readonly property string roundingPreset: values["Mem.options.appearance.rounding.preset"] ?? "normal"
        readonly property string barStyle: values["BarData.currentInfo.appearance.style"] ?? "float"
        readonly property bool barOutline: values["BarData.currentInfo.appearance.outline"] ?? false
        readonly property bool transparent: values["Mem.options.appearance.transparency.enabled"] ?? true
        readonly property int wmBorders: values["Mem.wm.borders"] ?? 1
        readonly property real gapsOut: Math.min(8, (values["Mem.wm.gaps_out"] ?? 6) * 0.55)
        readonly property real gapsIn: Math.min(6, (values["Mem.wm.gaps_in"] ?? 4) * 0.65)
        readonly property real winRadius: roundingPreset === "sharp" ? 1 : (roundingPreset === "large" ? 7 : 4)

        color: Colors.colLayer0
        radius: enableFrame || overlayCorners ? 9 : 3
        border.width: isCurrent ? 2 : 1
        border.color: isCurrent ? Colors.colSecondary : Colors.colOutline
        clip: true

        Rectangle {
            id: screenArea
            anchors.fill: parent
            anchors.margins: previewRoot.enableFrame ? 4 : 0
            color: Colors.colLayer1
            radius: previewRoot.overlayCorners ? 7 : (previewRoot.enableFrame ? 5 : 2)
            clip: true

            Rectangle {
                id: verticalBar
                z: 5
                width: 10
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: previewRoot.barStyle === "float" ? 4 : 0
                anchors.rightMargin: 0
                radius: previewRoot.barStyle === "float" ? 4 : (previewRoot.barStyle === "concave" ? 4 : 0)
                color: Colors.colLayer2
                opacity: previewRoot.transparent ? 0.72 : 1.0
                border.width: previewRoot.barOutline ? 1 : 0
                border.color: Colors.colOutlineVariant

                Column {
                    anchors.centerIn: parent
                    spacing: 3
                    Repeater {
                        model: 3
                        Rectangle {
                            width: 3
                            height: index === 0 ? 10 : 4
                            radius: 1.5
                            color: index === 0 ? Colors.colPrimary : Colors.colOutlineVariant
                        }
                    }
                }
            }

            RowLayout {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: verticalBar.right
                anchors.right: parent.right
                anchors.margins: previewRoot.gapsOut
                spacing: previewRoot.gapsIn

                Repeater {
                    model: 2

                    Rectangle {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        radius: previewRoot.winRadius
                        color: Colors.colLayer3
                        opacity: previewRoot.transparent ? 0.72 : 1.0
                        border.width: 1
                        border.color: previewRoot.wmBorders > 0 ? Colors.colPrimary : Colors.colOutline
                    }
                }
            }
        }
    }
}
