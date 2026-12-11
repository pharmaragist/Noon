pragma Singleton
import QtQuick
import Quickshell
import qs.common
import qs.common.utils
import qs.common.functions

Singleton {
    id: root
    readonly property var pkgsToUpdate: Object.keys(pkgProc?.data ?? {}).filter(k => pkgProc.data[k] === true)
    onPkgsToUpdateChanged: if (pkgsToUpdate.length > 0)
        console.error(pkgsToUpdate)
    readonly property bool firstRun: Mem.states.desktop.firstRun
    readonly property var list: Mem.pkgs.list
    readonly property string backend: Paths.scripts.packages
    property var status: ({})

    signal progress(string group, int percent, string message)
    signal error(string group, string message)

    function n(t) {
        return t.toLowerCase().trim();
    }

    function getStatus(onDone) {
        run([backend, "--status"], statusProc, () => {
            try {
                root.status = JSON.parse(statusProc.output);
            } catch (_) {}
            if (onDone)
                onDone(root.status);
        });
    }

    function install(group, inTerminal = false) {
        if (!group)
            return;
        if (!list.find(i => n(i.name) === n(group))) {
            console.error("Packages Error: This isn't a valid group");
            return;
        }
        if (inTerminal) {
            NoonUtils.runInTerminal("'" + backend + "' --install " + group);
            return;
        }
        run([backend, "--install", group], installProc, null);
    }

    function checkIfInstalled(group, onDone) {
        if (!group) {
            if (onDone)
                onDone(false);
            return;
        }
        run([backend, "--check", group], checkProc, exitCode => {
            if (onDone)
                onDone(exitCode === 0);
        });
    }

    function run(cmd, proc = installProc, onDone) {
        proc.running = false;
        proc.command = cmd;
        proc.running = true;
        const finish = exitCode => {
            proc.exited.disconnect(finish);
            if (onDone)
                onDone(exitCode);
        };
        proc.exited.connect(finish);
    }

    Process {
        id: installProc
        stdout: SplitParser {
            onRead: data => {
                try {
                    const ev = JSON.parse(data);
                    if (ev.event === "progress")
                        root.progress(ev.group, ev.percent, ev.message);
                    else if (ev.event === "error")
                        root.error(ev.group, ev.message);
                } catch (_) {}
            }
        }
        onStarted: console.log("Packages: " + command.join(" "))
    }

    Process {
        id: checkProc
    }

    Process {
        id: statusProc
        property string output: ""
        stdout: StdioCollector {
            onStreamFinished: statusProc.output = text.trim()
        }
        onStarted: console.log("Packages: " + command.join(" "))
    }

    Fetcher {
        id: pkgProc
        running: true
        onStarted: console.error(command.join(" "))
    }
    function checkForPackagesUpdates() {
        const pkgs = Mem.pkgs.pkgsToCheck ?? [];
        if (pkgs.length === 0)
            return;
        pkgProc.running = false;
        pkgProc.command = [Paths.scripts.checkPkgUpdate, "check", ...pkgs];
        pkgProc.running = true;
    }

    function updatePackages(pkgs = root.pkgsToUpdate) {
        if (!pkgs || pkgs.length === 0)
            return;
        NoonUtils.execDetached([Paths.scripts.checkPkgUpdate, "update", ...pkgs]);
    }

    Component.onCompleted: {
        checkForPackagesUpdates();
        getStatus();
    }
}
