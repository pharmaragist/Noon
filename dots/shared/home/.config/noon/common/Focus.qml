import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import qs.common

Scope {
    id: root
    property list<var> windows: []
    property bool active: false
    property bool dimAround: false
    readonly property var _G: Globals.common.states

    signal cleared

    function dismiss() {
        if (!root.active)
            return;
        root.active = false;
        root.cleared();
    }

    onActiveChanged: {
        const panel = windows[0];
        if (!panel || !panel.name)
            return;

        let next = Object.assign({}, _G.panelData);
        if (active) {
            for (const key of Object.keys(next))
                next[key] = false;
            next[panel.name] = false;
            _G.panelData = next;

            Qt.callLater(() => {
                if (!root.active)
                    return;
                let confirmed = Object.assign({}, _G.panelData);
                confirmed[panel.name] = true;
                _G.panelData = confirmed;
                if (panel.target)
                    panel.target.forceActiveFocus();
            });
        } else {
            next[panel.name] = false;
            _G.panelData = next;
        }
    }

    Connections {
        target: _G
        function onPanelDataChanged() {
            const panel = root.windows[0];
            if (root.active && panel && _G.panelData[panel.name] === false)
                root.dismiss();
        }
    }

    HyprlandFocusGrab {
        windows: root.windows
        active: Compositor.isHyprland && root.active
        onCleared: root.dismiss()
    }

    PanelWindow {
        visible: !Compositor.isHyprland && root.active
        screen: root.windows[0]?.screen ?? null
        color: root.dimAround ? Colors.methods.transparentize(Colors.colScrim, 0.5) : "transparent"

        exclusiveZone: -1
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "noon:focus-backdrop"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        MouseArea {
            anchors.fill: parent
            onPressed: root.dismiss()
        }
    }
}
