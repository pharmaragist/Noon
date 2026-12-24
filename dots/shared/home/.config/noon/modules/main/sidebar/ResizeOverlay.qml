import QtQuick
import qs.data
import qs.common
import qs.common.widgets

Item {
    id: root
    required property string cat
    property var catInfo: SidebarData._get(cat)
    anchors.fill: parent

    MaterialShapeWrappedSymbol {
        id: shape
        z: 999
        visible: text.length > 0
        anchors.centerIn: parent
        text: catInfo?.icon ?? ""
        iconSize: 76
        padding: 20
        shape: MaterialShape.Shape[catInfo?.shape]
    }
}
