pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Noon.DBus
import qs.common
import qs.common.utils
import qs.common.functions

Singleton {
    id: root

    readonly property var pkgsToUpdate: Object.keys(_updateMap)
    onPkgsToUpdateChanged: if (pkgsToUpdate.length > 0)
        console.error(pkgsToUpdate)
    readonly property bool firstRun: Mem.states.desktop.firstRun
    readonly property var list: Mem.pkgs.list
    readonly property string backend: Paths.scripts.packages
    property var status: ({})
    property var _updateMap: ({})
    property var _pendingMap: ({})
    property bool _checking: false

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

    function _tx(mode, method, args) {
        pk.call("CreateTransaction", [], path => {
            tx.mode = mode;
            tx.path = path;
            tx.active = true;
            tx.call(method, args, undefined, (_, err) => {
                root._checking = false;
                tx.active = false;
                root.error("updates", err);
            });
        }, (_, err) => {
            root._checking = false;
            root.error("updates", err);
        });
    }

    function checkForPackagesUpdates() {
        const pkgs = Mem.pkgs.pkgsToCheck ?? [];
        if (pkgs.length === 0 || _checking || !pk.available)
            return;
        _checking = true;
        _pendingMap = {};
        _tx("check", "GetUpdates", [{ dbusType: "t", value: 0 }]);
    }

    function updatePackages(pkgs = root.pkgsToUpdate) {
        if (!pkgs || pkgs.length === 0)
            return;
        const ids = pkgs.map(p => _updateMap[p]).filter(Boolean);
        if (ids.length === 0)
            return;
        _tx("update", "UpdatePackages", [
            { dbusType: "t", value: 0 },
            { dbusType: "as", value: ids }
        ]);
    }

    DBusProxy {
        id: pk
        bus: DBusProxy.System
        service: "org.freedesktop.PackageKit"
        path: "/org/freedesktop/PackageKit"
        iface: service
        onSignalReceived: name => {
            if (name === "UpdatesChanged")
                root.checkForPackagesUpdates();
        }
        onAvailableChanged: if (available)
            root.checkForPackagesUpdates();
    }

    DBusProxy {
        id: tx
        property string mode: ""
        bus: DBusProxy.System
        service: pk.service
        iface: "org.freedesktop.PackageKit.Transaction"
        active: false
        watchProperties: true

        onPropsChanged: {
            if (mode === "update" && props.Percentage !== undefined)
                root.progress("updates", props.Percentage, "");
        }

        onSignalReceived: (name, args) => {
            if (name === "Package" && mode === "check") {
                const pkgId = args[1];
                const pkgName = pkgId.split(";")[0];
                const targets = (Mem.pkgs.pkgsToCheck ?? []).map(n);
                if (targets.includes(root.n(pkgName)))
                    root._pendingMap = Object.assign({}, root._pendingMap, { [pkgName]: pkgId });
            } else if (name === "ErrorCode") {
                root.error("updates", args[1]);
            } else if (name === "Finished") {
                if (mode === "check") {
                    root._updateMap = root._pendingMap;
                    root._checking = false;
                } else if (mode === "update") {
                    root.checkForPackagesUpdates();
                }
                active = false;
            }
        }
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

    Component.onCompleted: getStatus()
}
