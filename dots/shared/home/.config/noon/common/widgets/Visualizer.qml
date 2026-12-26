import QtQuick
import Quickshell

import qs.common
import qs.common.utils
import qs.common.widgets
import qs.services

Item {
    id: root

    property bool active: false
    property string _mode: Mem.options.beats.visualizerMode
    property int mode: WaveVisualizer[_mode] !== undefined ? WaveVisualizer[_mode] : WaveVisualizer.Filled
    property color visualizerColor: Colors.colPrimary // , 0.35)
    property color secondaryColor: Colors.colSecondaryContainer
    property color tertiaryColor: Colors.colTertiaryContainer
    property color peakColor: Colors.colOnSurface
    property real maxVisualizerValue: 1000
    property real sensitivity: 1.6
    property int bars: 20
    property int cavaFramerate: 30
    property string source: "alsa_input.pci-0000_00_1f.3.analog-stereo"

    readonly property real level: waves.level
    readonly property real lows: waves.lows
    readonly property real avg: waves.avg
    readonly property real highs: waves.highs
    readonly property real peak: waves.peak

    CavaWatcher {
        id: watcher
        smoothing: 0
        barCount: root.bars
        framerate: root.cavaFramerate
        active: root.active
        source: root.source
    }

    WaveVisualizer {
        id: waves
        anchors.fill: parent
        visualizerType: root.mode
        points: watcher.data
        maxVisualizerValue: root.maxVisualizerValue
        sensitivity: root.sensitivity
        color: root.visualizerColor
        secondaryColor: root.secondaryColor
        tertiaryColor: root.tertiaryColor
        peakColor: root.peakColor
        live: root.active
    }
}
