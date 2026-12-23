import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import "render_utils.js" as RenderUtils

ColumnLayout {
    id: root

    property bool editing: false
    property bool renderMarkdown: false
    property bool enableMouseSelection: false
    property string segmentContent: ""
    property var messageData: ({})
    property bool done: true
    property bool thinking: false
    property bool forceDisableChunkSplitting: false
    property font font: Fonts.request("reading", Fonts.sizes.verylarge * Mem.states.sidebar.apis.fontScale)
    property string shownText: ""
    property bool fadeChunkSplitting: !forceDisableChunkSplitting && !editing && !/\n\|/.test(shownText)

    property var _formulaMap: ({})

    readonly property var mdTheme: ({
            baseSize: root.font.pixelSize > 0 ? root.font.pixelSize : 14,
            mono: Fonts.family.mono,
            fg: root.thinking ? Colors.colSubtext : Colors.colOnLayer1,
            sub: Colors.colSubtext,
            heading: Colors.colOnLayer1,
            link: Colors.colPrimary,
            accent: Colors.colPrimary,
            codeBg: Colors.colLayer2,
            codeFg: Colors.colPrimary,
            quoteBg: Colors.colLayer2,
            border: Colors.colLayer3,
            headerBg: Colors.colLayer2
        })

    Layout.fillWidth: true
    spacing: Padding.small

    function updateShownText() {
        shownText = RenderUtils.processText(segmentContent, LatexService, _formulaMap);
    }

    onEditingChanged: updateShownText()

    onSegmentContentChanged: {
        if (!segmentContent) {
            _formulaMap = ({});
            shownText = "";
            return;
        }
        updateShownText();
    }

    onShownTextChanged: chunksModel.values = RenderUtils.computeChunks(shownText, fadeChunkSplitting)
    onFadeChunkSplittingChanged: chunksModel.values = RenderUtils.computeChunks(shownText, fadeChunkSplitting)

    Timer {
        id: _refreshTimer
        interval: 50
        onTriggered: root.updateShownText()
    }

    Connections {
        target: LatexService
        function onRenderFinished(hash, imagePath) {
            const entry = root._formulaMap[hash];
            if (entry !== undefined) {
                if (imagePath)
                    entry.path = imagePath;
                entry.ready = true;
                _refreshTimer.start();
            }
        }
    }

    Repeater {
        id: textLinesRepeater

        model: ScriptModel {
            id: chunksModel
            values: []
        }

        delegate: Loader {
            required property int index
            required property string modelData
            Layout.fillWidth: true
            property string chunkText: modelData
            sourceComponent: root.editing ? editComp : viewComp
        }
    }

    Component {
        id: viewComp

        Text {
            readonly property string chunkText: parent ? parent.chunkText : ""

            width: parent ? parent.width : 0
            renderType: Text.NativeRendering
            font: root.font
            wrapMode: Text.Wrap
            color: root.thinking ? Colors.colSubtext : Colors.colOnLayer1
            textFormat: root.renderMarkdown ? Text.RichText : Text.PlainText
            text: root.renderMarkdown ? RenderUtils.mdToRichHtml(chunkText, root.mdTheme) : chunkText

            onLinkActivated: link => {
                Qt.openUrlExternally(link);
                Ipc.call(["sidebar", "hide"]);
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                hoverEnabled: true
                cursorShape: parent.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
            }
        }
    }

    Component {
        id: editComp

        TextEdit {
            readonly property string chunkText: parent ? parent.chunkText : ""

            width: parent ? parent.width : 0
            selectByMouse: true
            renderType: Text.NativeRendering
            font: root.font
            selectedTextColor: Colors.m3.m3onSecondaryContainer
            selectionColor: Colors.colSecondaryContainer
            wrapMode: TextEdit.Wrap
            color: Colors.colOnLayer1
            textFormat: TextEdit.PlainText
            text: chunkText

            onTextChanged: {
                if (root.editing)
                    root.segmentContent = text;
            }
        }
    }
}
