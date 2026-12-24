import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.common.utils
import "../quickToggles"

ListView {
    id: root

    property var excludeItems: []

    Layout.alignment: Qt.AlignHCenter
    spacing: Padding.normal
    Layout.margins: Padding.normal
    Layout.fillWidth: true
    Layout.preferredHeight: 74
    snapMode: ListView.SnapToItem
    orientation: Qt.Horizontal
    clip: true

    ScrollEdgeFade {
        target: root
        vertical: false
    }

    FolderListModel {
        id: quickTogglesFileModel
        nameFilters: ["*.qml"]
        folder: Qt.resolvedUrl("../quickToggles")
        showDirs: false
        showFiles: true
    }

    model: ScriptModel {
        values: {
            const all = quickTogglesFileModel.getArray("fileBaseName") || [];
            return all.filter(toggle => !root.excludeItems.includes(toggle));
        }
    }

    delegate: StyledLoader {
        anchors.verticalCenter: parent?.verticalCenter
        required property var modelData
        source: sanitizeSource("../quickToggles/", modelData)
        binds: {
            "showButtonName": () => false
        }
    }
}
