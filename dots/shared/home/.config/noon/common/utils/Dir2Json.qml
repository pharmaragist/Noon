import QtQuick
import Quickshell.Io
import qs.common

QtObject {
    id: root

    readonly property string binary: Paths.scripts.dir2json
    property string dir: "."
    property list<string> extensions: []
    property list<string> excludes: []
    property int recursionLevel: -1
    property int maxBytes: -1
    property bool showDirs: false
    property bool metadataOnly: false
    property bool includeAll: false

    property var entries: []
    property string error: ""
    readonly property bool running: _proc.running

    signal finished

    function run(): void {
        if (running)
            return;
        error = "";
        _proc.running = true;
    }

    function cancel(): void {
        _proc.running = false;
    }

    readonly property list<string> _args: {
        const a = [binary, "--dir", dir];
        if (extensions.length)
            a.push("--ext", extensions.join(","));
        if (excludes.length)
            a.push("--exclude", excludes.join(","));
        if (recursionLevel >= 0)
            a.push("--recursion-level", String(recursionLevel));
        if (maxBytes >= 0)
            a.push("--max-bytes", String(maxBytes));
        if (showDirs)
            a.push("--show-dirs");
        if (metadataOnly)
            a.push("--metadata-only");
        if (includeAll)
            a.push("--all");
        return a;
    }

    property Process _proc: Process {
        command: root._args
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text)
                    return;
                try {
                    root.entries = JSON.parse(text);
                    root.finished();
                } catch (e) {
                    root.error = e.message;
                }
            }
        }
        stderr: StdioCollector {
            id: _err
        }
        onExited: code => {
            if (code !== 0)
                root.error = _err.text.trim();
        }
    }
}
