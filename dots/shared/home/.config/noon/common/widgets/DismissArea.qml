import QtQuick
import qs.common

Rectangle {
    id: root
    required property StyledPanel panel
    property var target
    property bool active: false
    property bool dimAround: false
    readonly property var _G: Globals.common.states
    signal dismiss

    visible: root.active && !!root.target && !Compositor.isHyprland
    anchors.fill: parent
    color: dimAround ? Colors.methods.transparentize(Colors.colScrim, 0.5) : "transparent"
    z: root.target ? root.target.z - 1 : -1

    onActiveChanged: {
        const name = panel.name;
        if (!target || !name)
            return;

        let next = Object.assign({}, _G.panelData);

        if (active) {
            for (const key of Object.keys(next))
                next[key] = false;
            target.forceActiveFocus();
        } else {
            target.focus = false;
        }

        next[name] = active;
        _G.panelData = next;
    }

    Connections {
        target: _G
        function onPanelDataChanged() {
            if (root.active && _G.panelData[panel.name] === false)
                root.dismiss();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.visible
        onPressed: root.dismiss()
    }
}
