import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.common
import qs.common.widgets

Scope {
    id: root
    
    LazyLoader {
        id: barLoader
        active: Globals.waffle.barOpen
        component: Variants {
            model: Quickshell.screens
            delegate: PanelWindow { // Bar window
                id: barRoot
                required property var modelData
                screen: modelData
                exclusionMode: ExclusionMode.Ignore
                exclusiveZone: implicitHeight
                WlrLayershell.namespace: "quickshell:bar"

                anchors {
                    left: true
                    right: true
                    bottom: true
                    top: false
                }

                color: "transparent"
                implicitHeight: content.implicitHeight
                implicitWidth: content.implicitWidth

                WaffleBarContent {
                    id: content
                    anchors.fill: parent
                }
            }
        }
    }

    IpcHandler {
        target: "bar"

        function toggle(): void {
            Globals.waffle.barOpen = !Globals.waffle.barOpen
        }

        function close(): void {
            Globals.waffle.barOpen = false
        }

        function open(): void {
            Globals.waffle.barOpen = true
        }
    }

}
