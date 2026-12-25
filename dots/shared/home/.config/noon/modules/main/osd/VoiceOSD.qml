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
        active: VoiceService.recording
        closeDelay: 3000
        color: "transparent"

        Item {
            StyledRect {
                id: orbShell
                radius: 999
                clip: true
                implicitSize: 40
                opacity: VoiceService.sttReady || VoiceService.sttActive ? 1.0 : 0.45
                border.width: VoiceService.sttActive ? 3 : (VoiceService.sttReady ? 2 : 1)
                border.color: VoiceService.transcribing ? Colors.colSecondary : (VoiceService.recording ? Colors.colSecondaryContainer : (VoiceService.sttReady ? Colors.colOutline : "transparent"))
                anchors.centerIn: parent
                color: Colors.colLayer1

                SequentialAnimation on opacity {
                    running: VoiceService.transcribing || !VoiceService.sttReady
                    loops: Animation.Infinite
                    onRunningChanged: {
                        if (!running)
                            orbShell.opacity = 1.0;
                    }
                    NumberAnimation {
                        from: 1.0
                        to: 0.4
                        duration: VoiceService.transcribing ? 500 : 1000
                    }
                    NumberAnimation {
                        from: 0.4
                        to: 1.0
                        duration: VoiceService.transcribing ? 500 : 1000
                    }
                }

                Visualizer {
                    active: VoiceService.recording
                    anchors.fill: parent
                    sensitivity: 0.75
                    _mode: "NeuralMist"
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: VoiceService.sttReady || VoiceService.recording
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.BusyCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            VoiceService.cancelStt();
                        else
                            VoiceService.toggleDictation();
                    }
                }
            }
        }
    }
}
