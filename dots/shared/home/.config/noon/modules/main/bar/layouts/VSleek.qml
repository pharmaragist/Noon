import QtQuick
import qs.services
import qs.common
import "./../components"

Item {
    id: root

    property var barRoot: null

    PillWs {
        id: ws
        barSize: root.barRoot.barSize
        vertical: true
        barRoot: root.barRoot
        anchors.centerIn: parent
    }
}
