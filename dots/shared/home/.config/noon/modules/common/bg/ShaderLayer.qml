import QtQuick
import qs.common
import qs.common.utils
import qs.services

Item {
    id: root
    property bool active: true
    readonly property var opts: Mem.options.desktop.bg.shader
    readonly property string name: {
        const available = WallpaperService.availableShaders;
        const selected = opts.name;
        return available.includes(selected) ? selected : (available[0] ?? "");
    }
    readonly property string path: WallpaperService.shaderPathFor(root.name)
    readonly property bool ready: root.path.length > 0 && Paths.methods.exists(root.path)
    readonly property real quality: Math.max(0.1, Math.min(1, opts.quality))
    readonly property int framerate: Math.max(1, opts.framerate)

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
        property real speed: root.opts.speed
        property color colorA: root.colorFor(root.opts.colorA)
        property color colorB: root.colorFor(root.opts.colorB)
        property color colorC: root.colorFor(root.opts.colorC)

        layer.enabled: root.quality < 1
        layer.smooth: true
        layer.textureSize: Qt.size(resolution.x, resolution.y)
        blending: true
        visible: root.active && root.ready
        fragmentShader: root.ready ? Qt.resolvedUrl(root.path) : ""

        Timer {
            interval: Math.max(1, Math.round(1000 / root.framerate))
            running: root.active && root.ready && root.opts.speed > 0
            repeat: true
            onTriggered: shader.time += 1.0 / root.framerate
        }
    }
}
