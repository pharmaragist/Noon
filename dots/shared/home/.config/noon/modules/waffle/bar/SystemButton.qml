import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.common
import qs.common.widgets
import qs.modules.waffle.looks

BarButton {
    id: root

    checked: Globals.waffle.sidebarLeftOpen
    onClicked: {
        Globals.waffle.sidebarLeftOpen = !Globals.waffle.sidebarLeftOpen;
    }

    contentItem: Item {
        anchors.fill: parent
        implicitHeight: column.implicitHeight
        implicitWidth: column.implicitWidth
        Row {
            id: column
            anchors {
                top: parent.top
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 4

            IconHoverArea {
                id: internetHoverArea
                iconItem: FluentIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "wifi-1"
                    color: Looks.colors.inactiveIcon

                    FluentIcon {
                        anchors.fill: parent
                        icon: WIcons.internetIcon
                    }
                }
            }

            IconHoverArea {
                id: volumeHoverArea
                iconItem: FluentIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "speaker"
                    color: Looks.colors.inactiveIcon
                    
                    FluentIcon {
                        anchors.fill: parent
                        icon: WIcons.volumeIcon
                    }
                }
                onWheel: wheel => wheel.angleDelta.y > 0 ? AudioService.incrementVolume() : AudioService.decrementVolume()
            }

            IconHoverArea {
                id: batteryHoverArea
                visible: BatteryService?.available ?? false
                iconItem: FluentIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: WIcons.batteryLevelIcon
                    FluentIcon {
                        anchors.fill: parent
                        icon: WIcons.batteryIcon
                    }
                }
            }
        }
    }

    component IconHoverArea: MouseArea {
        id: hoverArea
        required property var iconItem
        anchors {
            top: parent.top
            bottom: parent.bottom
        }
        hoverEnabled: true
        implicitHeight: hoverArea.iconItem.implicitHeight
        implicitWidth: hoverArea.iconItem.implicitWidth

        onPressed: (event) => event.accepted = false; // Don't consume clicks

        children: [iconItem]
    }

    BarToolTip {
        extraVisibleCondition: root.shouldShowTooltip && internetHoverArea.containsMouse
        text: qsTr("%1\nInternet access").arg(NetworkService.ethernet ? qsTr("Network") : NetworkService.networkName)
    }
    BarToolTip {
        extraVisibleCondition: root.shouldShowTooltip && volumeHoverArea.containsMouse
        text: qsTr("Speakers (%1): %2") //
            .arg(AudioService.sink?.nickname || AudioService.sink?.description || qsTr("Unknown")) //
            .arg(AudioService.sink?.audio.muted ? qsTr("Muted") : `${Math.round(AudioService.sink?.audio.volume * 100) || 0}%`) //
    }
    BarToolTip {
        extraVisibleCondition: root.shouldShowTooltip && batteryHoverArea.containsMouse
        text: qsTr("Battery: %1%2") //
            .arg(`${Math.round(BatteryService.percentage * 100) || 0}%`) //
            .arg(BatteryService.isPluggedIn ? (" " + qsTr("(Plugged in)")) : "")
    }
}
