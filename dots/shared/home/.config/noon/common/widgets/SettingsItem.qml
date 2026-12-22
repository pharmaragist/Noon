import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledRect {
    id: root

    property bool _expanded: false
    property string icon: ""
    property string name: ""
    property string description: ""
    property string key: ""
    property string type: "switch"
    property string actionName: ""
    property bool reloadOnChange: false
    property string store: "options"
    property var colors: Colors
    property real minValue: 0
    property real maxValue: 1
    property real stepValue: 1
    property bool canRefresh: false
    property string actionIcon: ""
    property var refreshAction
    property var values: []
    property bool fillHeight: false
    property string textPlaceholder: "text"
    property var widget: null
    property var widgetProps: null
    property var releaseAction: null
    property int count: -1
    readonly property var base: Mem[store || "options"] ?? Mem.options
    readonly property var configValue: key ? key.split(".").reduce((o, k) => o?.[k], base) : undefined
    readonly property bool isActive: ["spin", "slider", "sliderStops"].includes(type) ? configValue > minValue : !!configValue
    readonly property int contentHeight: type === "widget" ? custom._item?.implicitHeight ?? 0 : (row.item?.controlHeight ?? 0) + Padding.huge

    function setConfigValue(value) {
        if (!key || value === undefined || value === configValue)
            return;
        const parts = key.split("."), last = parts.pop();
        parts.reduce((o, k) => o[k] || (o[k] = {}), base)[last] = value;
        if (reloadOnChange)
            reloadPrompt.restart();
    }

    property Timer reloadPrompt: Timer {
        interval: 600
        onTriggered: NoonUtils.requestDialog("assure", {
            title: "Restart",
            description: "For changes to take Effect",
            acceptText: "Accept",
            onAccepted: () => NoonUtils.reload()
        })
    }

    function controlProps() {
        const range = {
            from: () => minValue,
            to: () => maxValue,
            value: () => configValue
        };
        switch (type) {
        case "spin":
        case "slider":
            return range;
        case "sliderStops":
            return Object.assign(range, {
                step: () => stepValue
            });
        case "combobox":
            return {
                _model: () => values,
                currentIndex: () => Math.max(0, values.findIndex(v => (v?.name ?? v) === configValue))
            };
        case "text":
            return {
                implicitHeight: () => 47,
                placeholderText: () => textPlaceholder,
                text: () => String(configValue ?? "")
            };
        case "field":
            return {
                height: () => 400,
                wrapMode: () => Text.Wrap,
                background: () => null,
                font: () => Fonts.request("main", "large"),
                placeholderText: () => textPlaceholder,
                text: () => configValue ?? ""
            };
        case "action":
            return {
                releaseAction: () => () => root.releaseAction?.(),
                materialIcon: () => actionIcon
            };
        default:
            return {
                checked: () => !!configValue
            };
        }
    }

    topRadius: root.index === 0 ? Rounding.verylarge : Rounding.verytiny + 1
    bottomRadius: root.index === count - 1 ? Rounding.verylarge : Rounding.verytiny + 1
    Layout.fillWidth: true
    Layout.fillHeight: fillHeight
    Layout.preferredHeight: Math.max(80, contentHeight)
    color: enabled ? colors.colLayer2 : colors.colLayer2Disabled

    MouseArea {
        anchors.fill: parent
        enabled: root.type === "switch" || root.type === "action"
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            feedback.restart();
            row.item?.animateIcon();
            if (root.type === "action")
                root.releaseAction?.();
            else
                root.setConfigValue(!root.configValue);
        }
    }

    Loader {
        id: row

        active: root.type !== "widget"
        visible: active
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            margins: Padding.veryhuge
        }
        sourceComponent: RowLayout {
            readonly property real controlHeight: control._item?.implicitHeight ?? 0
            spacing: Padding.huge

            function animateIcon() {
                spin.restart();
            }

            StyledRect {
                visible: root.type !== "field"
                Layout.preferredWidth: 45
                Layout.preferredHeight: 45
                radius: Rounding.full
                color: root.isActive ? root.colors.colPrimary : root.colors.colSurfaceContainerHighest

                Symbol {
                    id: symbol
                    anchors.centerIn: parent
                    fill: 1
                    font.pixelSize: 20
                    text: root.icon
                    color: root.isActive ? root.colors.colOnPrimary : root.colors.colOnLayer3
                    Behavior on color {
                        CAnim {}
                    }
                    RotationAnimator on rotation {
                        id: spin
                        running: false
                        from: 0
                        to: 360
                        duration: 250
                        easing.type: Easing.OutQuad
                    }
                }
            }

            ColumnLayout {
                visible: root.type !== "field"
                Layout.fillWidth: true
                Layout.rightMargin: Padding.huge

                StyledText {
                    Layout.fillWidth: true
                    text: root.name
                    truncate: true
                    color: root.colors.colOnLayer2
                    font.pixelSize: Fonts.sizes.normal
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: !!text && !root._expanded
                    text: root.description.trim()
                    truncate: true
                    color: root.colors.colSubtext
                    font.pixelSize: Fonts.sizes.small
                }
            }

            StyledLoader {
                id: control

                property bool ready: false
                source: sanitizeSource("", ({
                        spin: "StyledSpinBox",
                        slider: "StyledSlider",
                        sliderStops: "StyledSliderStops",
                        combobox: "StyledComboBox",
                        text: "MaterialTextField",
                        field: "StyledTextField",
                        action: "RippleButtonWithIcon"
                    })[root.type] ?? "StyledSwitch")
                Layout.fillWidth: root.type === "field"
                Layout.fillHeight: root.fillHeight
                Layout.minimumWidth: ({
                        slider: 120,
                        sliderStops: 120,
                        combobox: 165,
                        text: 165
                    })[root.type] ?? 0
                onSourceChanged: ready = false
                onLoaded: {
                    const props = root.controlProps();
                    for (const p in props)
                        if (p in item)
                            item[p] = Qt.binding(props[p]);
                    if ("enabled" in item)
                        item.enabled = Qt.binding(() => root.enabled);
                    ready = true;
                }
            }

            Loader {
                active: root.canRefresh
                visible: active
                Layout.leftMargin: -Padding.normal
                sourceComponent: RippleButtonWithIcon {
                    materialIcon: "refresh"
                    colBackground: Colors.colSurfaceContainerHighest
                    implicitSize: 45
                    releaseAction: () => root.refreshAction?.()
                }
            }

            Connections {
                target: control._item
                enabled: control.ready
                ignoreUnknownSignals: true

                function onClicked() {
                    feedback.restart();
                    spin.restart();
                    root.setConfigValue(control._item.checked);
                }
                function onMoved() {
                    root.setConfigValue(control._item.value);
                }
                function onValueChanged() {
                    root.setConfigValue(control._item.value);
                }
                function onEditingFinished() {
                    root.setConfigValue(control._item.text);
                }
                function onCurrentIndexChanged() {
                    const v = root.values[control._item.currentIndex];
                    root.setConfigValue(v?.name ?? v ?? "");
                }
            }
        }
    }

    StyledLoader {
        id: custom

        anchors.fill: parent
        enabled: !!root.widget && root.type === "widget"
        visible: enabled
        shown: enabled
        source: sanitizeSource("", root.widget)
        binds: if (!!root.widgetProps)
            root.widgetProps
    }

    SequentialAnimation {
        id: feedback

        ScaleAnimator {
            target: root
            from: 1
            to: 0.98
            duration: 50
        }
        ScaleAnimator {
            target: root
            from: 0.98
            to: 1
            duration: 100
        }
    }
}
