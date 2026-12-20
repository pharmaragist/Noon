import QtQuick
import qs.common

Rectangle {
    id: root
    required property StyledPanel panel
    property var target
    property bool active: false
    property bool dimAround: false
    property bool haze: false
    readonly property var _G: Globals.common.states
    signal dismiss

    visible: opacity > 0 && !!target && !Compositor.isHyprland
    opacity: active ? 1 : 0
    anchors.fill: parent
    color: dimAround ? Colors.methods.transparentize(Colors.colScrim, 0.5) : "transparent"
    z: target ? target.z - 1 : -1

    Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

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
        enabled: root.active
        onPressed: root.dismiss()
    }

    BottomHaze {
        active: root.haze
        height: Screen.height * 0.75
    }
}
