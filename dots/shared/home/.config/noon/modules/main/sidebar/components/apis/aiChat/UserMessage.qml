import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    property int messageIndex
    property var messageData
    property var messageInputField
    property bool enableMouseSelection: false
    property bool renderMarkdown: false
    readonly property bool editing: actionBar.editing
    readonly property string contentText: root.messageData?.content ?? ""
    readonly property var attachments: root.messageData?.attachments ?? []

    anchors.left: parent?.left
    anchors.right: parent?.right
    clip: true
    height: Math.max(contentCol.implicitHeight + Padding.silly, 55)

    function iconForExt(ext) {
        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp"].includes(ext))
            return "image";
        if (["pdf", "md", "txt", "doc", "docx"].includes(ext))
            return "description";
        if (["zip", "tar", "gz", "7z"].includes(ext))
            return "folder_zip";
        return "draft";
    }

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Padding.normal

        StyledText {
            visible: root.messageData?.queued ?? false
            Layout.rightMargin: Padding.massive + 5
            Layout.alignment: Qt.AlignRight
            text: "Queued"
            font.pixelSize: Fonts.sizes.small
            color: Colors.colSubtext
        }

        WrapperRectangle {
            Layout.maximumWidth: root.width - Padding.huge
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: Padding.huge
            color: Colors.colLayer2
            radius: Rounding.huge
            margin: Padding.large
            leftMargin: Padding.huge
            rightMargin: Padding.huge

            child: ColumnLayout {
                spacing: Padding.normal

                Repeater {
                    model: root.attachments

                    delegate: StyledRect {
                        id: fileCard
                        required property var modelData
                        readonly property string fileName: FileUtils.fileNameForPath(String(modelData ?? ""))
                        readonly property string ext: {
                            const idx = fileName.lastIndexOf(".");
                            return idx > 0 ? fileName.slice(idx + 1).toLowerCase() : "";
                        }

                        Layout.fillWidth: true
                        implicitHeight: 46
                        radius: Rounding.normal
                        color: Colors.colLayer3
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Padding.small
                            spacing: Padding.normal

                            StyledRect {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                radius: Rounding.small
                                color: Colors.colSecondaryContainer

                                Symbol {
                                    anchors.centerIn: parent
                                    icon: root.iconForExt(fileCard.ext)
                                    iconSize: 17
                                    fill: 1
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: fileCard.fileName
                                    font: Fonts.request("main", "small")
                                    color: Colors.colOnLayer3
                                    truncate: true
                                }

                                StyledText {
                                    visible: fileCard.ext.length > 0
                                    text: fileCard.ext.toUpperCase()
                                    font.pixelSize: Fonts.sizes.verysmall
                                    color: Colors.colSubtext
                                }
                            }
                        }
                    }
                }

                Loader {
                    id: bodyLoader
                    Layout.fillWidth: true
                    sourceComponent: (root.editing || root.enableMouseSelection) ? editBody : viewBody
                }
            }
        }

        MessageActionBar {
            id: actionBar
            Layout.alignment: Qt.AlignRight
            Layout.rightMargin: Padding.massive
            messageIndex: root.messageIndex
            messageData: root.messageData
        }
    }

    Component {
        id: viewBody

        Text {
            font: Fonts.request("reading", Fonts.sizes.verylarge * Mem.states.sidebar.apis.fontScale)
            color: Colors.colOnLayer2
            wrapMode: Text.Wrap
            renderType: Text.NativeRendering
            textFormat: Text.PlainText
            text: root.contentText
        }
    }

    Component {
        id: editBody

        TextEdit {
            focus: root.editing
            readOnly: !root.editing
            selectByMouse: true
            font: Fonts.request("reading", Fonts.sizes.verylarge * Mem.states.sidebar.apis.fontScale)
            color: Colors.colOnLayer2
            selectedTextColor: Colors.m3.m3onSecondaryContainer
            selectionColor: Colors.colSecondaryContainer
            wrapMode: TextEdit.Wrap
            renderType: Text.NativeRendering
            textFormat: TextEdit.PlainText
            text: root.contentText
        }
    }
}
