import QtQuick
import QtQuick.Layouts
import qs.data
import qs.services
import qs.common
import qs.common.utils
import qs.common.widgets

Scope {
    id: background

    Variants {
        model: MonitorsInfo.all

        StyledPanel {
            id: backgroundPanel
            required property var modelData
            screen: modelData
            name: "bg"
            _layer: "Background"
            color: "transparent"
            exclusiveZone: -1
            fill: true

            BgView {}
        }
    }
    Variants {
        model: Compositor.isNiri ? MonitorsInfo.all : []

        StyledPanel {
            id: backdrop
            required property var modelData
            screen: modelData
            name: "backdrop"
            _layer: "Background"
            color: "transparent"
            exclusiveZone: -1
            fill: true
            keyboardFocus: false

            BlurredImage {
                anchors.fill: parent
                source: WallpaperService.currentWallpaper
                blurSize: 2
                blurMax: 64
                blur:true
                tint: true
                tintColor: Colors.m3.m3secondary
            }
        }
    }
}
