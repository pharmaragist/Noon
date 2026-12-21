import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.services

Variants {
    model: MonitorsInfo.focused

    MobileBlobPanel {
        id: root
        required property var modelData
        targetScreen: modelData
        persistKey: "voice_orb"
        length: 55
        depth: 55
        active: SttService.recording
        closeDelay: 3000

        Item {
            StyledRect {
                id: orbShell
                radius: 999
                clip: true
                implicitSize: 40
                opacity: SttService.ready || SttService.active ? 1.0 : 0.45
                border.width: SttService.active ? 3 : (SttService.ready ? 2 : 1)
                border.color: SttService.transcribing ? Colors.colSecondary : (SttService.recording ? Colors.colSecondaryContainer : (SttService.ready ? Colors.colOutline : "transparent"))
                anchors.centerIn: parent
                color: Colors.colLayer1

                SequentialAnimation on opacity {
                    running: SttService.transcribing || !SttService.ready
                    loops: Animation.Infinite
                    onRunningChanged: {
                        if (!running)
                            orbShell.opacity = 1.0;
                    }
                    NumberAnimation {
                        from: 1.0
                        to: 0.4
                        duration: SttService.transcribing ? 500 : 1000
                    }
                    NumberAnimation {
                        from: 0.4
                        to: 1.0
                        duration: SttService.transcribing ? 500 : 1000
                    }
                }

                Visualizer {
                    active: SttService.recording
                    anchors.fill: parent
                    sensitivity: 0.75
                    _mode: "NeuralMist"
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: SttService.ready || SttService.recording
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            SttService.cancel();
                        else
                            SttService.toggle();
                    }
                }
            }
        }
    }
}
