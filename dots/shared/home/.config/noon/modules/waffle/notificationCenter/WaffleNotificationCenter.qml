import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.common
import qs.common.widgets

Scope {
    id: root

    Connections {
        target: Globals.waffle

        function onSidebarRightOpenChanged() {
            if (Globals.waffle.sidebarRightOpen) panelLoader.active = true;
        }
    }

    Loader {
        id: panelLoader
        active: Globals.waffle.sidebarRightOpen
        sourceComponent: PanelWindow {
            id: panelWindow
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:wNotificationCenter"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            HyprlandFocusGrab {
                id: focusGrab
                active: Compositor.isHyprland
                windows: [panelWindow]
                onCleared: content.close();
            }

            MouseArea {
                anchors.fill: parent
                enabled: !Compositor.isHyprland
                onPressed: content.close()
            }

            MouseArea {
                anchors.fill: content
            }

            Connections {
                target: Globals.waffle
                function onSidebarRightOpenChanged() {
                    if (!Globals.waffle.sidebarRightOpen) content.close();
                }
            }

            NotificationCenterContent {
                id: content
                anchors {
                    top: parent.top
                    bottom: parent.bottom
                    right: parent.right
                }
                width: implicitWidth

                onClosed: {
                    Globals.waffle.sidebarRightOpen = false;
                    panelLoader.active = false;
                }
            }
        }
    }

    function toggleOpen() {
        Globals.waffle.sidebarRightOpen = !Globals.waffle.sidebarRightOpen;
    }

    IpcHandler {
        target: "sidebarRight"

        function toggle() {
            root.toggleOpen();
        }
    }

}
