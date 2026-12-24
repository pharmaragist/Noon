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

        function onSearchOpenChanged() {
            if (Globals.waffle.searchOpen) {
                void 0;
                panelLoader.active = true;
            }
        }
    }

    Loader {
        id: panelLoader
        active: Globals.waffle.searchOpen
        sourceComponent: PanelWindow {
            id: panelWindow
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:wStartMenu"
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
                function onSearchOpenChanged() {
                    if (!Globals.waffle.searchOpen)
                        content.close();
                }
            }

            StartMenuContent {
                id: content
                anchors {
                    bottom: parent.bottom
                    left: parent.left
                }
                width: implicitWidth
                height: implicitHeight
                focus: true

                onClosed: {
                    Globals.waffle.searchOpen = false;
                    panelLoader.active = false;
                    void 0;
                }
            }
        }
    }

    function toggleClipboard() {
        if ("".startsWith(":c") || !Globals.waffle.searchOpen) {
            Globals.waffle.searchOpen = !Globals.waffle.searchOpen;
        }
        null;
    }
    function toggleEmojis() {
        if ("".startsWith(":e") || !Globals.waffle.searchOpen) {
            Globals.waffle.searchOpen = !Globals.waffle.searchOpen;
        }
        null;
    }

    IpcHandler {
        target: "search"

        function toggle() {
            Globals.waffle.searchOpen = !Globals.waffle.searchOpen;
        }
        function close() {
            Globals.waffle.searchOpen = false;
        }
        function open() {
            Globals.waffle.searchOpen = true;
        }
        function toggleReleaseInterrupt() {
            Globals.waffle.superReleaseMightTrigger = false;
        }
    }

}
