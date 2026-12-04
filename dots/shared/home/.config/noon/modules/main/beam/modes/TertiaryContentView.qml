import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.common
import qs.common.widgets
import qs.common.utils
import qs.services
import qs.data
import "../applets"

ContentViewItem {
    id: view
    readonly property alias focusItem: inputField
    readonly property alias inputText: inputField.text

    Item {
        id: content
        anchors.centerIn: parent
        width: 560
        height: 70

        function sendMessage() {
            BeamData.executeCommand();
            BeamData.reset();
            view.dismiss();
            inputField.text = "";
        }

        Binding {
            target: BeamData
            property: "query"
            value: inputField.text
        }

        RowLayout {
            anchors.fill: parent
            spacing: Padding.huge

            GB {
                Layout.leftMargin: Padding.large
                materialIcon: BeamData.getIcon()
                toggled: inputField.focus
                releaseAction: () => Globals.main.beam.reason = "hints"
                StyledToolTip {
                    content: "Need Help ? Click for cheats"
                    // extraVisibleCondition: parent.containsMouse
                }
            }

            StyledTextField {
                id: inputField
                Layout.fillWidth: true
                Layout.fillHeight: true
                focus: root.reveal
                placeholderText: BeamData.config?.placeholder ?? "Say Something"
                text: BeamData.query
                background: null
                selectionColor: Colors.colPrimaryContainer
                selectedTextColor: Colors.m3.m3onPrimaryContainer
                color: Colors.colOnLayer0
                placeholderTextColor: Colors.colSubtext
                selectByMouse: true
                leftPadding: Padding.large
                rightPadding: Padding.large
                font: Fonts.request("main", "large")

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape:
                        view.dismiss();
                        event.accepted = true;
                        break;
                    case Qt.Key_Return:
                        content.sendMessage();
                        event.accepted = true;
                        break;
                    case Qt.Key_Tab:
                        const hint = BeamData.activeHint;
                        if (hint) {
                            BeamData.query = BeamData.autocomplete(hint);
                            event.accepted = true;
                        }
                        break;
                    }
                }
            }

            AppletsFactory {}

            RippleButtonWithIcon {
                id: sendButton
                Layout.rightMargin: Padding.large
                buttonRadius: this.height / 2
                enabled: toggled
                toggled: BeamData.query.length > 0
                implicitSize: 45
                materialIcon: "arrow_upward"
                releaseAction: () => {
                    content.sendMessage();
                }
            }
        }
    }
    component GB: GroupButtonWithIcon {
        buttonRadius: this.height / 2
        iconSize: 22
        baseSize: 45
        animateIcon: true
        Layout.fillWidth: false
        Layout.fillHeight: false
    }
}
