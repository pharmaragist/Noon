pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.common
import qs.common.widgets
import Qt.labs.synchronizer
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
Scope {
    id: overviewScope
    property bool dontAutoCancelSearch: false

    Variants {
        id: overviewVariants
        model: Quickshell.screens

        Loader {
            id: panelLoader
            required property var modelData
            active: false
            Connections {
                target: Globals.waffle
                function onOverviewOpenChanged() {
                    if (Globals.waffle.overviewOpen)
                        panelLoader.active = true;
                }
            }
            sourceComponent: PanelWindow {
                id: root
                property string searchingText: ""
                readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.screen)
                property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)
                screen: panelLoader.modelData

                WlrLayershell.namespace: "quickshell:wTaskView"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                color: "transparent"

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                TaskViewContent {
                    id: taskViewContent
                    anchors.fill: parent

                    Component.onCompleted: {
                        taskViewContent.forceActiveFocus();
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            Globals.waffle.overviewOpen = false;
                        }
                    }

                    Connections {
                        target: Globals.waffle
                        function onOverviewOpenChanged() {
                            if (!Globals.waffle.overviewOpen)
                                taskViewContent.close();
                        }
                    }
                    onClosed: panelLoader.active = false
                }
            }
        }
    }

    IpcHandler {
        target: "taskView"

        function toggle() {
            Globals.waffle.overviewOpen = !Globals.waffle.overviewOpen;
        }
        function workspacesToggle() {
            Globals.waffle.overviewOpen = !Globals.waffle.overviewOpen;
        }
        function close() {
            Globals.waffle.overviewOpen = false;
        }
        function open() {
            Globals.waffle.overviewOpen = true;
        }
        function toggleReleaseInterrupt() {
            Globals.waffle.superReleaseMightTrigger = false;
        }
        function clipboardToggle() {
            overviewScope.toggleClipboard();
        }
    }

}
