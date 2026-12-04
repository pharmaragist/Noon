import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.common.utils
import qs.services
import qs.data
import "quickToggles"
import "sliders"

Item {
    id: root

    property var panelWindow

    implicitHeight: contentLayout.implicitHeight + Padding.large
    Layout.fillWidth: true

    ColumnLayout {
        id: contentLayout

        spacing: Padding.normal

        anchors {
            fill: parent
            bottomMargin: Padding.large
            topMargin: Padding.normal
        }

        RowLayout {
            Layout.fillWidth: true

            DateUptime {}
            ButtonGroup {
                GroupButtonWithIcon {
                    baseSize: 40
                    buttonRadius: 20
                    materialIcon: "settings"
                    materialIconFill: 1
                    altAction: () => {
                        NoonUtils.execDetached([Mem.hypr.editor, Paths.shellConfigs + "/options.json"]);
                        Ipc.call(["sidebar", "hide"]);
                    }
                    releaseAction: () => {
                        Ipc.call(["sidebar", "hide"]);
                        Qt.callLater(() => Ipc.call(["apps", "settings"]));
                    }
                }

                GroupButtonWithIcon {
                    baseSize: 40
                    buttonRadius: 20
                    materialIcon: "power_settings_new"
                    materialIconFill: 1
                    releaseAction: () => Ipc.call(["sidebar", "reveal", "Session"])
                }
            }
        }

        Group {
            visible: Mem.options.sidebar.appearance.showSliders ?? false
            implicitHeight: sliders.implicitHeight + Padding.massive

            ColumnLayout {
                id: sliders

                spacing: Padding.verysmall

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Padding.huge
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Padding.verysmall

                BrightnessSlider {}
                VolumeOutputSlider {}
                VolumeInputSlider {}
            }
        }
        Group {
            id: mainGroup
            Layout.preferredHeight: grid.implicitHeight + Padding.massive * 1.5
            Layout.fillWidth: true
            radius: Rounding.massive
            ColumnLayout {
                id: grid
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.margins: Padding.huge
                spacing: Padding.normal
                Repeater {
                    id: mainRepeater
                    model: [
                        {
                            items: ["NetworkToggle", "BluetoothToggle"]
                        },
                        {
                            items: ["NightLightToggle", "AppearanceToggle"]
                        },
                        {
                            items: ["PhoneToggle", "TransparencyToggle"]
                        }
                    ]
                    delegate: ButtonGroup {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: Padding.normal

                        Repeater {
                            model: modelData.items
                            delegate: StyledLoader {
                                required property var modelData
                                Layout.fillWidth: true
                                source: sanitizeSource("quickToggles/", modelData)
                                onLoaded: _item.showButtonName = true
                            }
                        }
                    }
                }
            }
        }
        ListView {
            Layout.alignment: Qt.AlignHCenter
            spacing: Padding.normal
            Layout.margins: Padding.normal
            Layout.fillWidth: true
            Layout.preferredHeight: 74
            snapMode: ListView.SnapToItem
            orientation: Qt.Horizontal
            clip: true

            ScrollEdgeFade {
                target: parent
                // anchors.margins: -root.anchors.margins
                vertical: false
            }

            model: ScriptModel {
                values: {
                    let final = [];
                    let flatLarge = [];
                    const all = quickTogglesFileModel.getArray("fileBaseName") || [];

                    mainRepeater.model.forEach(item => {
                        flatLarge = flatLarge.concat(item.items);
                    });

                    all.forEach(toggle => {
                        if (!flatLarge.includes(toggle)) {
                            final.push(toggle);
                        }
                    });

                    return final;
                }
            }

            delegate: StyledLoader {
                anchors.verticalCenter: parent?.verticalCenter
                required property var modelData
                source: sanitizeSource("quickToggles/", modelData)
                binds: {
                    "showButtonName": () => false
                }
            }
        }
    }

    component DateUptime: RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 45
        spacing: 0

        ShellLogo {
            Layout.topMargin: -Padding.normal
            implicitSize: 45
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
        }

        ColumnLayout {
            spacing: 0
            Layout.alignment: Qt.AlignTop
            StyledText {
                font.pixelSize: Fonts.sizes.verylarge
                color: Colors.colOnLayer0
                text: DateTimeService.date
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignLeft
                Layout.leftMargin: Padding.large
            }
            StyledText {
                font.pixelSize: Fonts.sizes.normal
                color: Colors.colSubtext
                text: {
                    const days = Math.floor((DateTimeService.clock.date - SysInfoService.distroAge) / 86400000);
                    const age = isNaN(days) ? "" : days + (days === 1 ? " day ago" : " days ago");
                    return "Up for " + DateTimeService.uptime + (age ? ", " + age : "");
                }
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignLeft
                Layout.leftMargin: Padding.large
            }
        }
    }
    component Group: LayerRect {
        Layout.fillWidth: true
        radius: Rounding.verylarge
    }

    FolderListModel {
        id: quickTogglesFileModel
        nameFilters: ["*.qml"]
        folder: Qt.resolvedUrl("./quickToggles")
        showDirs: false
        showFiles: true
    }
}
