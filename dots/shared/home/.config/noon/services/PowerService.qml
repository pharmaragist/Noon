pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string currentMode: {
        const profile = (tlpState?.text() ?? "").trim().split(/\s+/)[0];
        const modes = {
            "0": "performance",
            "1": "balanced",
            "2": "power-saver"
        };
        return modes[profile] ?? "balanced";
    }
    readonly property Process proc: Process {}

    readonly property string icon: {
        const data = {
            "performance": "bolt",
            "balanced": "balance",
            "power-saver": "eco"
        };
        return data[currentMode] ?? "balance";
    }

    function switchMode() {
        const next = {
            "performance": "balanced",
            "balanced": "power-saver",
            "power-saver": "performance"
        };
        set(next[currentMode] ?? "performance");
    }

    function set(mode) {
        proc.running = false;
        proc.command = ["pkexec", "tlp", mode];
        proc.running = true;
    }

    FileView {
        id: tlpState
        path: "/run/tlp/last_pwr"
        watchChanges: true
        blockLoading: true
        onFileChanged: this.reload()
    }
}
