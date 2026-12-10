import QtQuick
import QtQuick.Layouts
import qs.data
import qs.services
import qs.common
import qs.common.utils
import qs.common.widgets

Variants {
    model: Compositor.isNiri ? MonitorsInfo.all : []

    StyledPanel {
        id: backdrop
        required property var modelData
        screen: modelData
        layerName: "backdrop"
        _layer: "Background"
        name: "backdrop"
        color: "transparent"
        exclusiveZone: -1
        fill: true
        keyboardFocus: false

        StyledLoader {
            active: backdrop.current !== "none"
            anchors.fill: parent
            sourceComponent: {
                const av = {
                    "blur": blurComp,
                    "shader": shaderComp
                };
                return av[backdrop.current ?? "blur"];
            }
            binds: ({
                    active: () => Compositor.overviewOpen
                })
        }

        readonly property string current: Mem.options.desktop.special.currentNiriOverviewMode
        readonly property Component shaderComp: ShaderLayer {}
        readonly property Component blurComp: BlurredImage {
            anchors.fill: parent
            source: WallpaperService.currentWallpaper
            blurSize: 2
            blurMax: 50
            blur: true
            tint: true
            tintLevel: 0.025
        }
    }
}
