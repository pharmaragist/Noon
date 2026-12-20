import QtQuick

QtObject {
    id: root
    required property var target
    required property var data
    property bool enabled: true
    Component.onCompleted: assign()
    onDataChanged: assign()

    function assign() {
        if (!target || !data || !enabled)
            return;
        for (const key of Object.keys(data)) {
            target[key] = Qt.binding(() => {
                const value = data[key];
                return typeof value === "function" ? value() : value;
            });
        }
    }
}
