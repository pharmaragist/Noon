import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    property int messageIndex
    property var messageData
    property var messageInputField
    property bool enableMouseSelection: false
    property bool renderMarkdown: true
    property bool editing: false

    readonly property bool isLive: root.messageData ? !root.messageData.done : false
    readonly property string thinkSource: root.isLive ? Harness.liveThinkText : (root.messageData?.thinkText ?? "")
    readonly property bool thinkDone: root.isLive ? ((Harness.liveContent ?? "").length > 0) : true
    readonly property list<var> messageBlocks: ((root.thinkSource.trim().length > 0) ? [{
                type: "think",
                content: root.thinkSource,
                completed: root.thinkDone
            }] : []).concat(TextUtils.splitMarkdownBlocks(root.isLive ? Harness.liveContent : (root.messageData?.content ?? "")))

    readonly property var toolGroups: {
        const tools = root.messageData?.tools ?? [];
        if (tools.length === 0) return [];

        const groups = [];
        let current = [];

        for (let i = 0; i < tools.length; i++) {
            const t = tools[i];
            const needsApproval = (root.messageData?.functionPending ?? false) &&
                  t.callID !== "" &&
                  t.callID === root.messageData?.permissionCallID;

            if (needsApproval) {
                if (current.length > 0) {
                    groups.push(current);
                    current = [];
                }
                groups.push([t]);
            } else {
                current.push(t);
            }
        }
        if (current.length > 0) groups.push(current);
        return groups;
    }

    anchors.left: parent?.left
    anchors.right: parent?.right
    clip: true
    height: Math.max(columnLayout.implicitHeight + Padding.massive, 50)

    HoverHandler {
        id: hovered
    }

    ColumnLayout {
        id: columnLayout
        anchors.right: parent.right
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Padding.normal

        MessageLoadingIndicator {
            id: loading
            visible: loading.loading
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            messageData: root.messageData
            blockCount: root.messageBlocks.length
            done: root.isLive ? Harness.liveDone : (root.messageData?.done ?? true)
            queued: root.messageData?.queued ?? false
        }

        StyledText {
            visible: root.messageData?.queued ?? false
            Layout.alignment: Qt.AlignLeft
            text: "Queued"
            font.pixelSize: Fonts.sizes.small
            color: Colors.colSubtext
        }

        Repeater {
            model: root.toolGroups
            delegate: Loader {
                required property var modelData
                property var items: modelData
                Layout.fillWidth: true
                sourceComponent: modelData.length > 1 ? groupComp : singleComp
            }
        }

        Component {
            id: singleComp
            ToolCallBlock {
                property var item: parent.items[0]
                tool: item?.tool ?? ""
                callID: item?.callID ?? ""
                input: item?.input ?? ""
                output: item?.output ?? ""
                status: item?.status ?? ""
                raw: item
                messageData: root.messageData
            }
        }

        Component {
            id: groupComp
            ToolCallGroup {
                tools: parent.items
                messageData: root.messageData
            }
        }

        Loader {
            Layout.fillWidth: true
            active: (root.messageData?.widgetType ?? "") === "status"
            visible: active
            sourceComponent: StyledRect {
                radius: Rounding.large
                color: Colors.colLayer2
                border.width: 1
                border.color: Colors.colLayer3
                clip: true
                implicitHeight: statusCol.implicitHeight + Padding.huge * 2

                ColumnLayout {
                    id: statusCol
                    anchors {
                        fill: parent
                        margins: Padding.huge
                    }
                    spacing: Padding.large

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Padding.small

                        Image {
                            source: Harness.backendIcon(Harness.backend)
                            sourceSize: Qt.size(20, 20)
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            fillMode: Image.PreserveAspectFit
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: qsTr("Session Stats")
                            font: Fonts.request("title", "large")
                            color: Colors.colOnLayer2
                        }

                        StyledText {
                            text: Harness.backend
                            font: Fonts.request("mono", "small")
                            color: Colors.colPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Padding.small

                        Repeater {
                            model: (root.messageData?.content ?? "").split("\n").filter(l => l.length > 0)
                            delegate: RowLayout {
                                required property string modelData
                                Layout.fillWidth: true
                                spacing: Padding.normal

                                StyledText {
                                    text: modelData.split(":")[0]
                                    font: Fonts.request("main", "small")
                                    color: Colors.colSubtext
                                    Layout.preferredWidth: 110
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: modelData.substring(modelData.indexOf(":") + 1).trim()
                                    font: Fonts.request("mono", "small")
                                    color: Colors.colOnLayer2
                                    wrapMode: Text.Wrap
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        visible: {
                            const cu = Harness.contextUsage;
                            return cu && cu.size > 0;
                        }
                        Layout.fillWidth: true
                        spacing: Padding.small

                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                text: qsTr("Context usage")
                                font: Fonts.request("main", "small")
                                color: Colors.colSubtext
                            }
                            Item { Layout.fillWidth: true }
                            StyledText {
                                text: {
                                    const cu = Harness.contextUsage;
                                    return cu && cu.size > 0 ? Math.round(100 * cu.used / cu.size) + "%" : "";
                                }
                                font: Fonts.request("mono", "small")
                                color: Colors.colOnLayer2
                            }
                        }

                        StyledProgressBar {
                            Layout.fillWidth: true
                            valueBarWidth: width
                            valueBarHeight: 8
                            highlightHeight: 8
                            trackHeight: 10
                            rounding: Rounding.full
                            value: {
                                const cu = Harness.contextUsage;
                                return cu && cu.size > 0 ? Math.min(1, cu.used / cu.size) : 0;
                            }
                            highlightColor: {
                                const cu = Harness.contextUsage;
                                const p = cu && cu.size > 0 ? cu.used / cu.size : 0;
                                return p > 0.85 ? Colors.colError : p > 0.65 ? Colors.colTertiary : Colors.colPrimary;
                            }
                            trackColor: Colors.colLayer3
                            showProgressIndicator: false
                            animateOnStart: true
                        }
                    }

                    ColumnLayout {
                        visible: (Harness.tokenCount?.total ?? -1) > 0
                        Layout.fillWidth: true
                        spacing: Padding.small

                        RowLayout {
                            Layout.fillWidth: true
                            StyledText {
                                text: qsTr("Turn tokens")
                                font: Fonts.request("main", "small")
                                color: Colors.colSubtext
                            }
                            Item { Layout.fillWidth: true }
                            StyledText {
                                text: {
                                    const tc = Harness.tokenCount;
                                    const cost = (Harness.turnCost && Harness.turnCost.amount != null) ? ("  ·  $" + Number(Harness.turnCost.amount).toFixed(4)) : "";
                                    return tc ? (tc.input + " in / " + tc.output + " out" + cost) : "";
                                }
                                font: Fonts.request("mono", "small")
                                color: Colors.colOnLayer2
                            }
                        }

                        StyledProgressBar {
                            Layout.fillWidth: true
                            valueBarWidth: width
                            valueBarHeight: 8
                            highlightHeight: 8
                            trackHeight: 10
                            rounding: Rounding.full
                            value: {
                                const tc = Harness.tokenCount;
                                return (tc && tc.total > 0) ? Math.min(1, tc.input / tc.total) : 0;
                            }
                            highlightColor: Colors.colSecondary
                            trackColor: Colors.colLayer3
                            showProgressIndicator: false
                            animateOnStart: true
                        }
                    }

                    ColumnLayout {
                        visible: Boolean(Harness.quota && Array.isArray(Harness.quota.groups) && Harness.quota.groups.length > 0)
                        Layout.fillWidth: true
                        spacing: Padding.normal

                        Repeater {
                            model: {
                                const out = [];
                                for (const g of (Harness.quota?.groups ?? [])) {
                                    for (const b of (g.buckets ?? [])) {
                                        if (typeof b.remaining === "number") {
                                            out.push({
                                                label: `${g.name} · ${b.window || b.name}`,
                                                remaining: b.remaining,
                                                percent: Math.max(0, Math.min(100, Math.round(b.remaining * 100))),
                                                resetShort: Harness.formatResetDuration(b.resetAt ?? "")
                                            });
                                        }
                                    }
                                }
                                return out;
                            }
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: Padding.verysmall

                                RowLayout {
                                    Layout.fillWidth: true
                                    StyledText {
                                        text: modelData.label
                                        font: Fonts.request("main", "small")
                                        color: Colors.colSubtext
                                        truncate: true
                                        Layout.fillWidth: true
                                    }
                                    StyledText {
                                        text: modelData.percent + "%" + (modelData.resetShort ? (" (" + modelData.resetShort + ")") : "")
                                        font: Fonts.request("mono", "small")
                                        color: modelData.percent < 25 ? Colors.colError : modelData.percent < 60 ? "#F59E0B" : Colors.colOnLayer2
                                    }
                                }

                                StyledProgressBar {
                                    Layout.fillWidth: true
                                    valueBarWidth: width
                                    valueBarHeight: 8
                                    highlightHeight: 8
                                    trackHeight: 10
                                    rounding: Rounding.full
                                    value: Math.max(0, Math.min(1, modelData.remaining))
                                    highlightColor: modelData.percent < 25 ? Colors.colError : modelData.percent < 60 ? "#F59E0B" : Colors.colSuccess
                                    trackColor: Colors.colLayer3
                                    showProgressIndicator: false
                                    animateOnStart: true
                                }
                            }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            spacing: Padding.small
            Layout.fillWidth: true
            visible: (root.messageData?.widgetType ?? "") !== "status"

            Repeater {
                model: ScriptModel {
                    values: root.messageBlocks
                }
                delegate: DelegateChooser {
                    role: "type"

                    DelegateChoice {
                        roleValue: "text"
                        MessageTextBlock {
                            editing: root.editing
                            renderMarkdown: root.renderMarkdown && (modelData.content ?? "").length < 8000
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            messageData: root.messageData
                            done: root.isLive ? Harness.liveDone : (root.messageData?.done ?? false)
                            thinking: root.isLive ? Harness.liveThinking : false
                            forceDisableChunkSplitting: root.messageData?.content?.includes("```") ?? true
                        }
                    }

                    DelegateChoice {
                        roleValue: "code"
                        MessageCodeBlock {
                            editing: root.editing
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            segmentLang: modelData.lang
                            messageData: root.messageData
                            thinking: root.isLive ? Harness.liveThinking : false
                        }
                    }

                    DelegateChoice {
                        roleValue: "think"
                        MessageThinkBlock {
                            editing: actionBar.editing
                            renderMarkdown: root.renderMarkdown
                            enableMouseSelection: root.enableMouseSelection
                            segmentContent: modelData.content
                            messageData: root.messageData
                            done: root.isLive ? Harness.liveDone : (root.messageData?.done ?? false)
                            completed: modelData.completed ?? false
                        }
                    }
                }
            }
        }

        Flow {
            visible: (root.messageData?.annotationSources?.length ?? 0) > 0
            spacing: 5
            Layout.fillWidth: true

            Repeater {
                model: ScriptModel {
                    values: root.messageData?.annotationSources ?? []
                }
                delegate: AnnotationSourceButton {
                    required property var modelData
                    displayText: modelData.text
                    url: modelData.url
                }
            }
        }

        MessageActionBar {
            id: actionBar
            readonly property bool hasText: ((root.isLive ? Harness.liveContent : (root.messageData?.content ?? "")).trim().length > 0)
            visible: (root.isLive ? Harness.liveDone : (messageData?.done ?? true)) && hasText
            Layout.leftMargin: Padding.large
            Layout.alignment: Qt.AlignLeft
            messageIndex: root.messageIndex
            messageData: root.messageData
        }
    }
}
