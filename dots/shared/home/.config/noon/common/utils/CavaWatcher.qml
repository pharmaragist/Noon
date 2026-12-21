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

    readonly property string _configText: `[general]\nbars = ${barCount}\nframerate = ${framerate}\n\n[input]\nmethod = ${input}\nsource = ${source}\n\n[output]\nmethod = raw\ndata_format = ascii\nascii_max_range = 1000\nraw_target = /dev/stdout\n`

    function _resizeBuffers() {
        root.data = new Array(root.barCount).fill(0.0);
        root._previousWeights = new Array(root.barCount).fill(0.0);
    }

    function _restartIfActive() {
        if (proc.running) {
            proc.running = false;
            proc.running = true;
        }
    }

    Component.onCompleted: _resizeBuffers()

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
        running: root.active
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
            if (!running) {
                if (root.active)
                    root.active = false;
                root._resizeBuffers();
            }
        }
    }
}
