import QtQuick
import qs.services
import qs.modules.waffle.looks

OSDValue {
    id: root
    iconName: WIcons.volumeIcon
    value: AudioService.sink?.audio.volume ?? 0

    Connections {
        // Listen to volume changes
        target: AudioService.sink?.audio ?? null
        function onVolumeChanged() {
            if (AudioService.ready)
                root.timer.restart();
        }
        function onMutedChanged() {
            if (AudioService.ready)
                root.timer.restart();
        }
    }
}
