import QtQuick
import Quickshell.Io

QtObject {
    id: root

    property var data: []
    property bool active: false
    property int smoothing: 1
    property int barCount: 30
    property int framerate: 60
    property string input: "pulse"
    property string source: "auto"

    property var _previousWeights: []
    property bool _ready: false
    property bool _restarting: false

    readonly property int _evenBars: Math.max(2, barCount % 2 === 0 ? barCount : barCount - 1)
    readonly property string _configText: `[general]\nbars = ${_evenBars}\nframerate = ${framerate}\n\n[input]\nmethod = ${input}\nsource = ${source}\n\n[output]\nmethod = raw\ndata_format = ascii\nascii_max_range = 1000\nraw_target = /dev/stdout\n`

    function _resizeBuffers() {
        root.data = new Array(root.barCount).fill(0.0);
        root._previousWeights = new Array(root.barCount).fill(0.0);
    }

    function _restartIfActive() {
        if (!root._ready || !root.active)
            return;
        root._restarting = true;
        restartTimer.restart();
    }

    property Timer restartTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: root._restarting = false
    }

    Component.onCompleted: {
        _resizeBuffers();
        root._ready = true;
    }

    onSmoothingChanged: _previousWeights = new Array(barCount).fill(0.0)
    onBarCountChanged: {
        _resizeBuffers();
        _restartIfActive();
    }
    onFramerateChanged: _restartIfActive()
    onInputChanged: _restartIfActive()
    onSourceChanged: _restartIfActive()

    property Process proc: Process {
        id: proc
        running: root.active && !root._restarting
        command: ["sh", "-c", "printf '%s' \"$1\" | cava -p /dev/stdin", "sh", root._configText]

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (!root.active || line.length === 0)
                    return;

                const parts = line.split(";");
                if (parts.length < root.barCount)
                    return;

                const sf = 1.0 / (root.smoothing + 1.0);
                const inv = 1.0 - sf;
                const next = new Array(root.barCount);

                for (let i = 0; i < root.barCount; ++i) {
                    const sample = (parseInt(parts[i], 10) || 0) * 65.535;
                    const val = (sample / 32.0) * sf + root._previousWeights[i] * inv;
                    root._previousWeights[i] = next[i] = val;
                }

                root.data = next;
            }
        }

        onRunningChanged: {
            if (!running && !root._restarting)
                root._resizeBuffers();
        }
    }
}
