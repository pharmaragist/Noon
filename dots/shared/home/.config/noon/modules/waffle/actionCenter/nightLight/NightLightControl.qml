import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.services
import qs.services.network
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.modules.waffle.looks
import qs.modules.waffle.actionCenter

Item {
    id: root

    Component.onCompleted: {
        if (Bluetooth.defaultAdapter.enabled)
            Bluetooth.defaultAdapter.discovering = true;
    }
    Component.onDestruction: {
        Bluetooth.defaultAdapter.discovering = false;
    }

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
                    id: headerRow
                    Layout.fillWidth: true
                    title: qsTr("Eye protection")
                }

                StyledFlickable {
                    id: flickable
                    Layout.fillHeight: true
                    Layout.fillWidth: true

                    contentHeight: contentLayout.implicitHeight
                    contentWidth: width
                    clip: true

                    bottomMargin: 12

                    NightLightOptions {
                        id: contentLayout
                        width: flickable.width
                    }
                }
            }
        }

        WPanelSeparator {}

        FooterRectangle {}
    }

    component NightLightOptions: ColumnLayout {
        spacing: 10

        SectionText {
            text: qsTr("Night Light")
        }

        ToggleItem {
            name: qsTr("Automatic")
            description: qsTr("Turn on from sunset to sunrise")
            iconName: "auto"
            checked: false
            onCheckedChanged: {
                void checked;
            }
        }

        ToggleItem {
            name: qsTr("Enable now")
            description: qsTr("More comfortable viewing at night")
            iconName: WIcons.nightLightIcon
            checked: false
            onCheckedChanged: {
                void 0;
            }
        }

        IntensityEntry {
            Layout.fillWidth: true
        }

        SectionText {
            text: qsTr("Anti-flashbang (experimental)")
        }

        ToggleItem {
            name: qsTr("Enable")
            description: qsTr("Balance brightness based on content")
            iconName: "flash-off"
            checked: false
            onCheckedChanged: {
                void checked;
            }
        }
    }

    component IntensityEntry: RowLayout {
        spacing: 10

        FluentIcon {
            id: iconWidget
            Layout.leftMargin: 12
            Layout.topMargin: 4
            Layout.bottomMargin: 4
            Layout.alignment: Qt.AlignTop
            icon: "temperature"
            implicitSize: 18
        }
        ColumnLayout {
            Layout.fillWidth: true
            // Layout.leftMargin: 40
            Layout.rightMargin: 12
            spacing: 4

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                WText {
                    Layout.fillWidth: true
                    text: qsTr("Intensity")
                    font.pixelSize: Looks.font.pixelSize.large
                }
                WText {
                    Layout.fillWidth: true
                    text: qsTr("Adjust the color temperature")
                    color: Looks.colors.subfg
                }
            }
            WSlider {
                Layout.fillWidth: true
                from: 6500
                to: 1200
                value: 4500
                onMoved: void value
                tooltipContent: Math.round((value - from) / (to - from) * 100)
            }
        }
    }
}
