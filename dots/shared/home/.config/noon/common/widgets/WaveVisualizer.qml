import QtQuick
import qs.common
import "visualizers.js" as Drawing

Canvas {
    id: root

    enum Type {
        Filled,
        Bars,
        Waveform,
        CapsuleWaves,
        LineGlow,
        NeuralMist,
        BottomGlow,
        CloudOrb,
        VoicePills,
        WarmBars,
        AmbientWash
    }

    property var points: []
    property real maxVisualizerValue: 4000
    property real sensitivity: 1.6
    property real level: 0
    property real lows: 0
    property real avg: 0
    property real highs: 0
    property real peak: 0
    property bool live: true
    property color color: Colors.m3.m3primary
    property color secondaryColor: Colors.m3.m3secondary
    property color tertiaryColor: Colors.m3.m3tertiary
    property color peakColor: Colors.m3.m3onPrimary
    property int visualizerType: WaveVisualizer.Filled

    property real barSpacing: 2
    property real thickBarSpacing: 4
    property real thickBarCornerRadius: 6
    property real phase: 0
    property real _lastTs: 0

    readonly property var drawTable: ({
            [WaveVisualizer.Filled]: Drawing.drawFilled,
            [WaveVisualizer.Bars]: Drawing.drawBars,
            [WaveVisualizer.Waveform]: Drawing.drawWaveform,
            [WaveVisualizer.CapsuleWaves]: Drawing.drawCapsuleWaves,
            [WaveVisualizer.LineGlow]: Drawing.drawLineGlow,
            [WaveVisualizer.NeuralMist]: Drawing.drawNeuralMist,
            [WaveVisualizer.BottomGlow]: Drawing.drawBottomGlow,
            [WaveVisualizer.CloudOrb]: Drawing.drawCloudOrb,
            [WaveVisualizer.VoicePills]: Drawing.drawVoicePills,
            [WaveVisualizer.WarmBars]: Drawing.drawWarmBars,
            [WaveVisualizer.AmbientWash]: Drawing.drawAmbientWash
        })

    function updateMetrics() {
        var m = Drawing.computeMetrics(root.points, root.maxVisualizerValue, root.sensitivity);
        root.lows = m.lows;
        root.avg = m.avg;
        root.highs = m.highs;
        root.peak = m.peak;
        root.level = m.level;
    }

    function resetMetrics() {
        root.lows = 0;
        root.avg = 0;
        root.highs = 0;
        root.peak = 0;
        root.level = 0;
    }

    anchors.fill: parent
    renderTarget: Canvas.FramebufferObject
    renderStrategy: Canvas.Cooperative

    onPointsChanged: {
        if (!root.live) {
            return;
        }
        var now = Date.now();
        var dt = root._lastTs > 0 ? Math.min(0.1, (now - root._lastTs) * 0.001) : 0.033;
        root._lastTs = now;
        updateMetrics();
        root.phase += dt * (1.2 + root.level * 1.8);
        requestPaint();
    }
    onVisualizerTypeChanged: requestPaint()
    onSensitivityChanged: {
        if (root.live) {
            updateMetrics();
        }
        requestPaint();
    }
    onColorChanged: requestPaint()
    onSecondaryColorChanged: requestPaint()
    onTertiaryColorChanged: requestPaint()
    onPeakColorChanged: requestPaint()
    onLiveChanged: {
        root._lastTs = 0;
        if (!root.live) {
            resetMetrics();
        } else {
            updateMetrics();
        }
        requestPaint();
    }

    onPaint: {
        var ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);

        if (!root.live || !root.points || root.points.length < 2 || width <= 0 || height <= 0 || maxVisualizerValue <= 0) {
            return;
        }

        var drawFunc = drawTable[visualizerType] || Drawing.drawFilled;
        ctx.save();
        drawFunc(root, ctx, width, height, root.points.length, maxVisualizerValue);
        ctx.restore();
    }
}
