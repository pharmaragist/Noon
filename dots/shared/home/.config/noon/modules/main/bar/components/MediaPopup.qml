import QtQuick
import QtQuick.Layouts

import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    extraVisibilityCondition: MediaPlayerService?.players?.length > 0 ?? false
    contentMargins: 10

    contentItem: ColumnLayout {
        id: content
        spacing: 0
        Repeater {
            id: repeater
            model: MediaPlayerService.players
            delegate: PlayerItem {
                required property var modelData
                required property int index
                showBorder: index !== repeater.model.length - 1
                player: modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 120
                implicitWidth: 340
            }
        }
    }

    component PlayerItem: Item {
        id: root
        required property var player
        readonly property var colors: Colors
        property bool showBorder: true

        RowLayout {
            z: 2
            anchors.fill: parent
            anchors.margins: Padding.large
            spacing: Padding.huge

            StyledRect {
                Layout.leftMargin: Padding.small
                implicitSize: 90
                clip: true
                color: root.colors.colLayer1
                radius: Rounding.large

                Symbol {
                    z: 0
                    icon: "music_note"
                    iconSize: 24
                    color: root.colors.colOnLayer1
                    anchors.centerIn: parent
                }
                StyledImage {
                    z: 1
                    anchors.fill: parent
                    source: player?.trackArtUrl
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                spacing: Padding.small

                StyledText {
                    font: Fonts.request("title", "normal")
                    color: Colors.colOnSurface
                    text: this.methods.capitalizeFirstLetter(root.player.trackTitle)
                    truncate: true
                    Layout.fillWidth: true
                    Layout.maximumWidth: 300
                }

                StyledText {
                    font: Fonts.request("main", "small")
                    color: Colors.colSubtext
                    text: this.methods.capitalizeFirstLetter(root.player.trackArtist)
                    truncate: true
                    Layout.fillWidth: true
                    Layout.maximumWidth: 280
                }
            }
        }

        Rectangle {
            visible: root.showBorder
            implicitHeight: 1
            implicitWidth: parent?.width * 0.85
            anchors.top: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            color: Colors.colOutline
        }
    }
}
