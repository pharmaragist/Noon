import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.modules.waffle.looks
import qs.modules.waffle.actionCenter

Item {
    id: root
    property bool output: true

    WPanelPageColumn {
        anchors.fill: parent

        BodyRectangle {
            implicitHeight: 400
            implicitWidth: 50

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4

                HeaderRow {
                    Layout.fillWidth: true
                    title: root.output ? qsTr("Sound output") : qsTr("Sound input")
                }

                StyledFlickable {
                    id: flickable
                    Layout.fillHeight: true
                    Layout.fillWidth: true

                    contentHeight: contentLayout.implicitHeight
                    contentWidth: width
                    clip: true

                    AudioChoices {
                        id: contentLayout
                        width: flickable.width
                    }
                }
            }
        }

        WPanelSeparator {}

        FooterRectangle {
            WButton {
                id: moreSettingsButton
                anchors {
                    verticalCenter: parent.verticalCenter
                    left: parent.left
                }
                implicitHeight: 40
                implicitWidth: contentItem.implicitWidth + 30
                color: "transparent"

                onClicked: {
                    Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "sidebarLeft", "toggle"]);
                    Quickshell.execDetached(["bash", "-c", "pavucontrol"]);
                }

                contentItem: Item {
                    anchors.centerIn: parent
                    implicitWidth: buttonText.implicitWidth
                    WText {
                        id: buttonText
                        anchors.centerIn: parent
                        text: qsTr("More volume settings")
                        color: moreSettingsButton.pressed ? Looks.colors.fg : Looks.colors.fg1
                    }
                }
            }
        }
    }

    component AudioChoices: ColumnLayout {
        spacing: 4

        SectionText {
            text: root.output ? qsTr("Output device") : qsTr("Input device")
        }

        Repeater {
            model: ScriptModel {
                values: (Pipewire.nodes?.values ?? []).filter(n => (root.output ? n.isSink : !n.isSink) && !n.isStream && n.audio)
            }
            delegate: WChoiceButton {
                required property var modelData
                icon.name: WIcons.audioDeviceIcon(modelData)
                text: AudioService.friendlyDeviceName(modelData)
                checked: (root.output ? AudioService.sink : AudioService.source) === modelData
                onClicked: {
                    if (root.output) AudioService.setDefaultSink(modelData);
                    else AudioService.setDefaultSource(modelData);
                }
            }
        }

        WPanelSeparator {
            visible: false && root.output
            color: Looks.colors.bg2Hover
        }

        ////////////////////////////////////////////////////////////

        SectionText {
            visible: false && root.output
            text: qsTr("Sound effects")
        }

        WChoiceButton {
            visible: false && root.output
            text: qsTr("Off")
            checked: !false
            onClicked: void 0
        }

        WChoiceButton {
            visible: false && root.output
            text: "EasyEffects"
            checked: false
            onClicked: void 0
        }

        WPanelSeparator {
            color: Looks.colors.bg2Hover
        }

        ////////////////////////////////////////////////////////////

        SectionText {
            visible: false
            text: qsTr("Volume mixer")
        }

        VolumeEntry {
            node: root.output ? AudioService.sink : AudioService.source
            icon: root.output ? "speaker" : "mic-on"
            monochrome: true
        }

        Repeater {
            model: ScriptModel {
                values: (Pipewire.nodes?.values ?? []).filter(n => (root.output ? n.isSink : !n.isSink) && n.isStream && n.audio)
            }
            delegate: VolumeEntry {
                required property var modelData
                node: modelData
            }
        }
    }
}
