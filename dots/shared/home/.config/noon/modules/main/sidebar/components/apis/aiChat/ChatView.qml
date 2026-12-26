import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services
import qs.common.widgets

StyledRect {
    id: chatView
    clip: true
    color: "transparent"
    radius: Rounding.small

    property alias listView: messageListView

    ColumnLayout {
        anchors.fill: parent
        spacing: Padding.small

        ChatStatusBar {
            id: statusBar
            Layout.fillWidth: true
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Rounding.verylarge
            color: "transparent"

            ListView {
                id: messageListView
                z: 0

                anchors.fill: parent
                spacing: Padding.veryhuge
                reuseItems: true
                cacheBuffer: height * 3
                ScrollBar.vertical: StyledScrollBar {}
                property bool userScrolledUp: false
                onMovementStarted: userScrolledUp = !atYEnd
                onMovementEnded: userScrolledUp = !atYEnd
                onAtYEndChanged: userScrolledUp = !atYEnd
                clip: true

                onCountChanged: if (!userScrolledUp)
                    positionViewAtEnd()
                onContentHeightChanged: if (!userScrolledUp)
                    positionViewAtEnd()
                model: ScriptModel {
                    values: Harness.messageIDs.filter(id => Harness.messageByID[id]?.visibleToUser ?? true)
                }

                Keys.onPressed: event => {
                    if (event.modifiers === Qt.NoModifier) {
                        if (event.key === Qt.Key_PageUp) {
                            contentY = Math.max(0, contentY - height / 2);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_PageDown) {
                            contentY = Math.min(contentHeight - height, contentY + height / 2);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Home) {
                            contentY = 0;
                            userScrolledUp = true;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_End) {
                            positionViewAtEnd();
                            userScrolledUp = false;
                            event.accepted = true;
                        }
                    }
                }

                Behavior on contentY {
                    Anim {}
                }

                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property var msg: Harness.messageByID[modelData]
                    readonly property Component userComp: UserMessage {
                        messageIndex: index
                        messageData: msg
                        messageInputField: root.inputField
                    }
                    readonly property Component aiComp: AiMessage {
                        messageIndex: index
                        messageData: msg
                        messageInputField: root.inputField
                    }
                    anchors.left: parent?.left
                    anchors.right: parent?.right
                    anchors.margins: Padding.normal
                    implicitHeight: loader?.implicitHeight

                    Loader {
                        id: loader
                        anchors.left: parent.left
                        anchors.right: parent.right
                        sourceComponent: parent.msg?.role === "user" ? userComp : aiComp
                    }
                }
            }

            ScrollEdgeFade {
                target: messageListView
                color: Colors.colLayer0
                fadeSize: 60
            }
        }
    }

    PagePlaceholder {
        z: 2
        shown: Harness.messageIDs.length === 0
        icon: "cognition"
        title: "Harness"
        description: "Press '/' for commands, '@' for skills."
        shape: MaterialShape.Shape.PixelCircle
        iconSize: 74
    }
}
