import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services
import qs.data

BottomDialog {
    id: root

    property int comboWidth: 240
    z: 9999
    bottomAreaReveal: true
    hoverHeight: 230
    baseHeight: 70
    enableStagedReveal: false

    contentItem: RowLayout {
        anchors.fill: parent
        anchors.margins: Padding.verylarge

        StyledText {
            text: Paths.methods.collapsePath(Mem.options.looks.currentFolder) || "Select wallpaper folder..."
            color: Colors.colOnLayer1
            truncate: true
            verticalAlignment: Text.AlignVCenter
            Layout.fillWidth: true
            Layout.preferredHeight: 45
        }

        StyledComboBox {
            height: 45
            width: 165
            _model: ["Unsorted", "Name", "Time", "Size", "Type"]
            currentIndex: Math.max(0, model.findIndex(v => v.toLowerCase() === Mem.options.services.wallpapers.order.toLowerCase()))
            onCurrentIndexChanged: Mem.options.services.wallpapers.order = model[this.currentIndex]
        }

        RippleButtonWithIcon {
            materialIcon: "folder_open"
            implicitWidth: 45
            implicitHeight: 45
            colBackground: Colors.colLayer4
            onClicked: DBusService.pickFiles({
                title: "Select wallpaper folder",
                directory: true
            }, uris => {
                if (uris?.[0])
                    Mem.options.looks.currentFolder = uris[0];
            })
        }
    }
}
