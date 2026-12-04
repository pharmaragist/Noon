import QtQuick
import qs.common
import qs.common.utils
import qs.services

Item {
    id: root
    property bool active: true
    readonly property var opts: Mem.options.desktop.bg
    readonly property string name: {
        const available = WallpaperService.availableShaders;
        const selected = opts.shaderName;
        return available.includes(selected) ? selected : (available[0] ?? "");
    }
    readonly property string path: WallpaperService.shaderPathFor(root.name)
    readonly property bool ready: root.path.length > 0 && Paths.methods.exists(root.path)
    readonly property real quality: Math.max(0.1, Math.min(1, opts.shaderQuality))
    readonly property int framerate: Math.max(1, opts.shaderFramerate)

    function colorFor(token) {
        return Colors.methods.applyAlpha(Colors.byName(token), 1);
    }

    anchors.fill: parent

    ShaderEffect {
        id: shader
        anchors.fill: parent

        property real time: 0
        property vector2d resolution: Qt.vector2d(
            root.quality < 1 ? Math.max(1, Math.round(width * root.quality)) : width,
            root.quality < 1 ? Math.max(1, Math.round(height * root.quality)) : height
        )
        property real speed: root.opts.shaderSpeed
        property color colorA: root.colorFor(root.opts.shaderColorA)
        property color colorB: root.colorFor(root.opts.shaderColorB)
        property color colorC: root.colorFor(root.opts.shaderColorC)

        layer.enabled: root.quality < 1
        layer.smooth: true
        layer.textureSize: Qt.size(resolution.x, resolution.y)
        blending: true
        visible: root.active && root.ready
        fragmentShader: root.ready ? Qt.resolvedUrl(root.path) : ""

        Timer {
            interval: Math.max(1, Math.round(1000 / root.framerate))
            running: root.active && root.ready && root.opts.shaderSpeed > 0
            repeat: true
            onTriggered: shader.time += 1.0 / root.framerate
        }
    }
}
