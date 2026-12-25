import QtQuick
import qs.common
import qs.common.widgets
import qs.services

import "buddy" as Buddy

Variants {
    model: MonitorsInfo.focused

    MobileBlobPanel {
        id: root
        required property var modelData
        persistKey: "buddy"
        active: Mem.buddy.options.enabled
        length: Mem.buddy.options?.size ?? 55
        depth: Mem.buddy.options?.size ?? 55
        targetScreen: modelData
        hoverCursorShape: motion.petting ? Qt.PointingHandCursor : Qt.OpenHandCursor
        movable: true
        dimAround: VoiceService.recording && !VoiceService.liveActive ? 0.6 : 0
        style: Mem.buddy.options?.mode ?? "bulge"
        Item {
            visible: root.active
            anchors.fill: parent

            Buddy.Motion {
                id: motion
                panel: root
                hovered: hit.containsMouse
                hoverX: hit.mouseX / Math.max(1, hit.width)
                hoverY: hit.mouseY / Math.max(1, hit.height)
            }

            Item {
                id: orbShell
                anchors.fill: parent
                scale: hit.containsMouse || motion.glowActive ? 1.07 : 1
                Behavior on scale {
                    SAnim {}
                }

                Buddy.Eyes {
                    anchors.centerIn: parent
                    valence: motion.valence
                    arousal: motion.arousal
                    gazeX: motion.gazeX
                    gazeY: motion.gazeY
                    emote: motion.emote
                    bobbing: motion.bobbing
                    glowActive: motion.glowActive
                }

                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: root.dragging ? Qt.ClosedHandCursor : motion.petting ? Qt.PointingHandCursor : Qt.OpenHandCursor
                    onClicked: event => {
                        if (event.button === Qt.RightButton) {
                            stylePicker.requested = !stylePicker.requested;
                        } else {
                            stylePicker.requested = false;
                            motion.poke();
                        }
                    }
                }
            }

            Buddy.Bubble {
                anchorItem: orbShell
                side: root.liveSide ?? root.dockSide
                text: motion.bubbleText
                triggerTick: motion.bubbleTick
                suppressed: motion.quiet || root.dragging || root.detached || root.peel > 0.05 || root.settle.running || !root.active
            }

            Buddy.Settings {
                id: stylePicker
                targetScreen: root.targetScreen
                side: root.dockSide
                anchorBlob: root.blob
                suppressed: root.dragging || root.detached || root.peel > 0.05 || root.settle.running
                onPicked: style => motion.setStyle(style)
            }
        }
    }
}
