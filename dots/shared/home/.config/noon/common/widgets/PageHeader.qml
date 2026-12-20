import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.functions
import qs.common.widgets

RowLayout {
    id: root
    readonly property alias titleItem: titleArea
    readonly property alias subTitleItem: subTitleArea
    property var titleFont: Fonts.request("banner","subTitle")
    property var subTitleFont: Fonts.request("title","large", {
        weight: 750
    })

    property var target: parent?.parent.parent ?? null
    property alias title: titleArea.text
    property alias subTitle: subTitleArea.text
    property var colors: Colors
    property alias sideButton: sideButton
    Layout.fillWidth: true
    Layout.preferredHeight: 50
    Layout.margins: Padding.large

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Padding.small

        StyledText {
            id: titleArea
            truncate: true
            Layout.fillWidth: true
            font: root.titleFont
            color: root.colors.colOnLayer2
        }

        StyledText {
            id: subTitleArea
            visible: text.length > 0
            truncate: true
            Layout.fillWidth: true
            font: root.subTitleFont
            color: root.colors.colSubtext
        }
    }

    Item {
        Layout.fillWidth: true
    }

    GroupButtonWithIcon {
        id: sideButton
        visible: false
        materialIcon: "close"
        implicitSize: 42
        colors: root.colors
        releaseAction: () => {
            root.target.show = false;
        }
    }
}
