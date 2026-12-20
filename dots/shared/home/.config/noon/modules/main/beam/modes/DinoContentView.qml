import QtQuick
import qs.common
import qs.assets.dino
import "./"

ContentViewItem {
    id: root
    Item {
        width: 700
        height: 400
        anchors.centerIn: parent

        Dino {
            anchors.fill: parent
            anchors.margins: Padding.veryhuge
        }
    }
}
