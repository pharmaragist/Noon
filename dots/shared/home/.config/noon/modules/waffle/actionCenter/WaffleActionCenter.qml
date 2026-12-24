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

        function onSidebarLeftOpenChanged() {
            if (Globals.waffle.sidebarLeftOpen)
                panelLoader.active = true;
        }
    }

    Loader {
        id: panelLoader
        active: Globals.waffle.sidebarLeftOpen
        sourceComponent: PanelWindow {
            id: panelWindow
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:actionCenter"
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
                onCleared: content.close()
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
                function onSidebarLeftOpenChanged() {
                    if (!Globals.waffle.sidebarLeftOpen)
                        content.close();
                }
            }

            ActionCenterContent {
                id: content
                anchors {
                    bottom: parent.bottom
                    right: parent.right
                }
                width: implicitWidth
                height: implicitHeight

                onClosed: {
                    Globals.waffle.sidebarLeftOpen = false;
                    panelLoader.active = false;
                }
            }
        }
    }

    function toggleOpen() {
        Globals.waffle.sidebarLeftOpen = !Globals.waffle.sidebarLeftOpen;
    }

    IpcHandler {
        target: "sidebarLeft"

        function toggle() {
            root.toggleOpen();
        }
    }

    IpcHandler {
        target: "mediaControls"

        function toggle(): void {
            Globals.waffle.sidebarLeftOpen = !Globals.waffle.sidebarLeftOpen;
        }
    }

}
