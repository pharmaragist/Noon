import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.data
import qs.common
import qs.common.widgets

PopupWindow {
    id: root

    required property var anchorItem
    property string side: "right"
    property bool reveal: false
    property bool inhibit: false
    readonly property var hostWindow: anchorItem ? (anchorItem.QsWindow?.window ?? null) : null
    readonly property bool isPlugin: BeamData?.config?.isPlugin ?? false
    readonly property bool shown: !inhibit && reveal && hintText.length > 0 && root.hostWindow !== null
    readonly property string hintText: BeamData.activeHint
    readonly property var appEntry: BeamData.suggestedApp

    visible: root.shown || bg.opacity > 0
    color: "transparent"

    implicitWidth: Math.max(100, Math.max(popupText.contentWidth, anchorItem?.width - Padding.huge))
    implicitHeight: Math.max(100, Math.min(700, popupText.contentHeight))

    anchor.item: root.anchorItem
    anchor.edges: side === "top" ? Edges.Bottom : Edges.Top
    anchor.gravity: anchor.edges

    anchor.margins.top: side === "bottom" ? -Padding.normal : 0
    anchor.margins.bottom: side === "top" ? -Padding.normal : 0

    Rectangle {
        id: bg
        anchors.fill: parent

        radius: Rounding.huge
        color: Colors.colLayer0
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.92

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Colors.colShadow
            shadowBlur: 0.75
            blurMax: 16
            shadowVerticalOffset: 3
            shadowOpacity: 0.28
        }

        Behavior on opacity {
            Anim {}
        }
        Behavior on scale {
            Anim {}
        }

        RowLayout {
            id: row
            anchors.fill: parent
            anchors.margins: Padding.large
            spacing: Padding.veryhuge

            StyledIconImage {
                Layout.leftMargin: Padding.huge
                _source: root.appEntry?.icon ?? ""
                visible: BeamData.activeState === "launch"
                implicitSize: 48
            }

            StyledText {
                id: popupText
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: root.hintText ?? ""
                color: Colors.colOnSurface
                font: Fonts.request("title", 26)
            }
        }
    }
}
