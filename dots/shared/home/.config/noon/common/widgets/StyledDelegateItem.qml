import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

RippleButton {
    id: root

    property real mainScale: 1
    property string iconSource
    property var colors: Colors
    property bool active: toggled
    property int shapePadding: 6
    property var shape: MaterialShape.Shape.Cookie6Sided
    property string title: ""
    property string subtext: ""
    property color colSubtext: colors.colSubtext
    property color colTitle: colors.colOnLayer3
    property bool expanded: true
    property int extraRightPadding: 0
    property string materialIcon: "music_note"
    property int fill: 0
    readonly property bool isMinimumScale: mainScale < 0.35
    rippleDuration: 500
    width: parent?.width
    implicitHeight: 64 * mainScale
    colBackground: colors.colLayer3
    colBackgroundHover: colors.colLayer3Hover
    colBackgroundToggled: colors.colPrimaryContainer
    colBackgroundToggledHover: colors.colPrimaryContainerHover

    Loader {
        id: icon
        z: -1
        active: !root.isMinimumScale
        visible: active
        anchors {
            left: parent.left
            leftMargin: Padding.huge
            verticalCenter: parent.verticalCenter
        }
        sourceComponent: root.iconSource ? image : symbol
    }

    Component {
        id: image

        CroppedImage {
            clip: true
            asynchronous: true
            radius: Rounding.large * root.mainScale
            implicitSize: 50 * root.mainScale
            source: root.iconSource
        }
    }

    Component {
        id: symbol

        MaterialShapeWrappedSymbol {
            colors: root.colors
            shape: root.shape
            padding: Padding.large
            iconSize: root.mainScale * root.height / 2.5
            color: root.active ? root.colors.colPrimary : root.colors.colSecondaryContainer
            colSymbol: root.active ? root.colors.colOnPrimary : root.colors.colOnSecondaryContainer
            text: root.materialIcon
            fill: root.fill
        }
    }

    ColumnLayout {
        visible: root.expanded
        spacing: Padding.small
        anchors {
            left: icon.right
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Padding.large * root.mainScale
            rightMargin: (Padding.massive + root.extraRightPadding) * root.mainScale + Padding.verylarge
        }

        StyledText {
            Layout.fillWidth: true
            text: root.title
            truncate: true
            font.pixelSize: Math.max(9, Fonts.sizes.normal * root.mainScale)
            color: root.active ? root.colors.colOnPrimaryContainer : root.colTitle
        }
        StyledText {
            Layout.fillWidth: true
            visible: !!text && font.pixelSize >= 9
            text: root.subtext
            truncate: true
            font.pixelSize: Fonts.sizes.small * root.mainScale
            color: root.active ? root.colors.colOnPrimaryContainer : root.colSubtext
        }
    }
}
