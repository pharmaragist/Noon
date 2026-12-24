import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.common.utils
import "../quickToggles"

LayerRect {
    id: root

    property var model: [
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

    readonly property var toggleNames: {
        let flat = [];
        root.model.forEach(group => {
            flat = flat.concat(group.items);
        });
        return flat;
    }

    Layout.fillWidth: true
    Layout.preferredHeight: grid.implicitHeight + Padding.massive * 1.5
    radius: Rounding.massive

    ColumnLayout {
        id: grid
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.left: parent.left
        anchors.margins: Padding.huge
        spacing: Padding.normal

        Repeater {
            model: root.model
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
                        source: sanitizeSource("../quickToggles/", modelData)
                        onLoaded: _item.showButtonName = true
                    }
                }
            }
        }
    }
}
