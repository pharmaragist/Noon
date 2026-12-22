import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.data

RowLayout {
    id: root

    property bool reveal: false
    readonly property bool isPlugin: BeamData?.config?.isPlugin ?? false
    readonly property bool shown: reveal && hintText.length > 0
    readonly property string hintText: BeamData.activeHint ?? ""
    readonly property var appEntry: BeamData.suggestedApp

    visible: shown
    spacing: Padding.verylarge
    Layout.fillWidth: true
    Layout.margins: Padding.huge
    Layout.maximumHeight: Math.max(120, Math.min(600, popupText.contentHeight + Padding.massive * 2))

    StyledIconImage {
        Layout.leftMargin: Padding.huge
        _source: root.appEntry?.icon ?? ""
        visible: BeamData.activeState === "launch"
        implicitSize: 64
    }

    StyledFlickable {
        Layout.fillHeight: true
        Layout.fillWidth: true
        contentHeight: popupText.implicitHeight
        clip: true

        StyledTextArea {
            id: popupText

            width: parent.width
            wrapMode: Text.Wrap
            color: Colors.colOnLayer0
            textFormat: Text.PlainText
            text: root.hintText
            font: Fonts.request("reading", 24)
            horizontalAlignment: Text.AlignLeft
            readOnly: true
            selectByMouse: false
            selectByKeyboard: false

            SyntaxHighlighter {
                textEdit: popupText
                _definition: root.isPlugin ? "bash" : "plaintext"
            }
        }
    }
}
