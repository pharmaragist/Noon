import qs
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
Scope {
    id: root
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    Loader {
        id: sessionLoader
        active: Globals.waffle.sessionOpen
        onActiveChanged: {
            if (sessionLoader.active) SessionWarnings.refresh();
        }

        Connections {
            target: Globals.waffle
            function onScreenLockedChanged() {
                if (Globals.waffle.screenLocked) {
                    Globals.waffle.sessionOpen = false;
                }
            }
        }

        sourceComponent: PanelWindow { // Session menu
            id: sessionRoot
            visible: sessionLoader.active
            property string subtitle
            
            function hide() {
                Globals.waffle.sessionOpen = false;
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            // This is a big surface so we needa carefully choose the transparency,
            // or we'll get a large scary rgb blob
            color: "#000000"

            anchors {
                top: true
                left: true
                right: true
                bottom: true
            }

            Item {
                anchors.fill: parent
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Escape) {
                        sessionRoot.hide();
                    }
                }

                SessionScreenContent {
                    anchors.fill: parent
                }
            }
        }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            Globals.waffle.sessionOpen = !Globals.waffle.sessionOpen;
        }

        function close(): void {
            Globals.waffle.sessionOpen = false
        }

        function open(): void {
            Globals.waffle.sessionOpen = true
        }
    }

}
