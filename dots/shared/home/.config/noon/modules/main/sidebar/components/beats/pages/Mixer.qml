import qs.common
import qs.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import "../mixer"

SidebarItemContainer {
    id: root
    property bool showDeviceSelector: false
    property bool deviceSelectorInput
    property PwNode selectedDevice

    readonly property list<PwNode> appPwNodes: Pipewire.nodes.values.filter(node => node.isSink && node.isStream)

    Keys.onEscapePressed: bottomDialog.show = false

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Padding.small
        spacing: Padding.huge

        StyledRect {
            color: colors.colLayer1
            radius: Rounding.verylarge
            Layout.fillWidth: true
            Layout.fillHeight: true
            StyledListView {
                id: listView
                clip: true
                spacing: 3
                anchors.fill: parent
                anchors.margins: Padding.normal

                model: root.appPwNodes
                delegate: MixerItem {
                    list: listView
                    anchors.left: parent?.left
                    anchors.right: parent?.right
                    topRadius: index === 0 ? Rounding.verylarge : Rounding.verytiny
                    bottomRadius: index === listView.count - 1 ? Rounding.verylarge : Rounding.verytiny
                }
                PagePlaceholder {
                    visible: listView.count === 0
                    icon: "brand_awareness"
                    title: "Nothing Playing"
                    shape: MaterialShape.Shape.Bun
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: false
            implicitHeight: deviceSelectorRowLayout.implicitHeight + Padding.huge
            radius: Rounding.huge
            color: Colors.colSurfaceContainerLow

            ButtonGroup {
                id: deviceSelectorRowLayout
                anchors.fill: parent
                anchors.margins: Padding.normal
                AudioDeviceSelectorButton {
                    Layout.fillWidth: true
                    input: false
                    onClicked: {
                        bottomDialog.show = true;
                        root.deviceSelectorInput = false;
                    }
                }
                AudioDeviceSelectorButton {
                    Layout.fillWidth: true
                    input: true
                    onClicked: {
                        bottomDialog.show = true;
                        root.deviceSelectorInput = true;
                    }
                }
            }
        }
    }

    BottomDialog {
        id: bottomDialog
        hint: false
        show: root.showDeviceSelector
        baseHeight: 240
        enableStagedReveal: false
        bottomAreaReveal: false
        contentItem: ColumnLayout {
            id: dialogColumnLayout
            anchors.fill: parent
            anchors.margins: Padding.huge
            spacing: 0

            PageHeader {
                id: dialogTitle
                title: root.deviceSelectorInput ? "Select input device" : "Select output device"
            }
            PageSeparator {}

            StyledListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                hint: false
                clip: true
                model: ScriptModel {
                    values: Pipewire.nodes.values.filter(node => {
                        return !node.isStream && node.isSink !== root.deviceSelectorInput && node.audio;
                    })
                }
                delegate: StyledRadioButton {
                    id: radioButton
                    required property var modelData
                    anchors.left: parent?.left
                    anchors.right: parent?.right
                    anchors.leftMargin: Padding.large
                    description: modelData.description
                    checked: modelData.id === Pipewire.defaultAudioSink?.id
                    onCheckedChanged: {
                        if (!checked)
                            return;
                        if (root.deviceSelectorInput) {
                            Pipewire.preferredDefaultAudioSource = root.selectedDevice;
                        } else {
                            Pipewire.preferredDefaultAudioSink = root.selectedDevice;
                        }
                    }
                }
            }

            RowLayout {
                id: dialogButtonsRowLayout
                Layout.alignment: Qt.AlignRight

                Item {
                    Layout.fillWidth: true
                }
                DialogButton {
                    buttonText: "Done"
                    onClicked: bottomDialog.show = false
                }
            }
        }
    }
}
