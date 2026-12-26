import QtQuick
import qs.common
import qs.common.widgets
import qs.services

SwipeActionCard {
    id: root

    property string title: ""
    property string artist: ""
    property string coverArt: ""

    enableAnimations: false
    radius: root.hovered && !root.isOpen ? Rounding.silly : Rounding.verylarge
    scale: root.pressed && !root.isOpen ? 0.96 : 1
    colors: MediaPlayerService?.colors ?? Colors
    color: colors.colLayer2
    leftActionIcon: "folder_open"
    leftActionFilled: true
    rightActionIcon: "delete"
    leftActionColor: colors.colPrimary
    leftActionIconColor: colors.colOnPrimary
    rightActionColor: colors.colError
    rightActionIconColor: colors.colOnError
    toggleLeftFillOnClick: false
    toggleRightFillOnClick: false

    Behavior on radius {
        SAnim {}
    }

    Behavior on scale {
        SAnim {}
    }

    contentItem: Item {
        Symbol {
            visible: coverImg.status !== Image.Ready
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Padding.normal
            text: "music_note"
            font.pixelSize: 40
            color: root.colors.colSecondary
            opacity: 0.55
        }

        Image {
            id: coverImg
            anchors.fill: parent
            source: root.coverArt ? Qt.resolvedUrl(root.coverArt) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize: Qt.size(256, 256)
            visible: status === Image.Ready
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * 0.42
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "transparent"
                }
                GradientStop {
                    position: 0.5
                    color: Qt.alpha(root.colors.colShadow, 0.45)
                }
                GradientStop {
                    position: 1.0
                    color: Qt.alpha(root.colors.colShadow, 0.85)
                }
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Padding.normal
            width: 34
            height: 34
            radius: Rounding.full
            color: root.colors.colPrimary
            opacity: root.hovered && !root.isOpen ? 1 : 0
            scale: root.hovered && !root.isOpen ? 1 : 0.7

            Behavior on opacity {
                SAnim {}
            }

            Behavior on scale {
                SAnim {}
            }

            Symbol {
                anchors.centerIn: parent
                fill: 1
                text: "play_arrow"
                font.pixelSize: 19
                color: root.colors.colOnPrimary
            }
        }

        StyledText {
            id: artistText
            visible: !!root.artist
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Padding.verylarge
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Padding.verylarge
            anchors.rightMargin: Padding.verylarge
            text: root.artist
            truncate: true
            font: Fonts.request("main", Fonts.sizes.verysmall)
            color: Qt.alpha("#ffffff", 0.78)
        }

        StyledText {
            anchors.bottom: artistText.visible ? artistText.top : parent.bottom
            anchors.bottomMargin: artistText.visible ? Padding.tiny : Padding.verylarge
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Padding.verylarge
            anchors.rightMargin: Padding.verylarge
            text: root.title
            truncate: true
            font: Fonts.request("main", Fonts.sizes.small, {
                weight: Font.Medium
            })
            color: "#ffffff"
        }
    }
}
