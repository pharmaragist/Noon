pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils

Singleton {
    id: root

    property var snapshot: ({})
    readonly property string binary: Paths.scripts.xdg
    readonly property bool busy: snapshotFetcher.running || actionProc.running

    Component.onCompleted: root.refresh()

    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Fetcher {
        id: snapshotFetcher

        autoRun: false
        command: [root.binary, "snapshot"]

        onDataChanged: {
            if (!data)
                return;
            root.snapshot = data;
        }
    }

    Process {
        id: actionProc

        property string actionLabel: "Change default app"

        command: []

        stdout: StdioCollector {
            id: actionOutput
        }

        stderr: StdioCollector {
            id: actionError
        }

        onExited: exitCode => {
            const raw = actionOutput.text.trim() || actionError.text.trim();
            root.toastResult(raw, exitCode);
            NoonUtils.inlineTimer(() => root.refresh(), 300);
        }
    }

    function refresh() {
        snapshotFetcher.refresh();
    }

    function warn(message) {
        NoonUtils.toast({
            header: "DefaultApps",
            content: message,
            icon: "error",
            status: "error"
        });
    }

    function toastResult(raw, exitCode) {
        let data = {};
        try {
            data = JSON.parse(raw);
        } catch (e) {}
        const ok = data.ok !== false && exitCode === 0;
        NoonUtils.toast({
            header: "DefaultApps",
            content: data.message || (ok ? "Default app updated" : "Could not change default app"),
            icon: ok ? "check" : "error",
            status: ok ? "success" : "error"
        });
    }

    function defaultApp(category) {
        if (!category?.default)
            return null;
        const apps = category.apps ?? [];
        for (let i = 0; i < apps.length; i++)
            if (String(apps[i].id) === String(category.default))
                return apps[i];
        return null;
    }

    function defaultName(category) {
        const app = root.defaultApp(category);
        if (app)
            return app.name || app.id;
        return category?.default ? String(category.default).replace(/\.desktop$/, "") : "Not set";
    }

    function appMenuItems(category) {
        const items = [];
        const apps = category?.apps ?? [];
        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            const active = String(app.id) === String(category.default);
            items.push({
                text: app.name || app.id,
                materialIcon: active ? "check" : "apps",
                action: () => root.setDefault(category.id, app.id)
            });
        }
        if (!items.length) {
            items.push({
                text: "No system apps found",
                materialIcon: "error",
                action: () => {}
            });
        }
        return items;
    }

    function setDefault(categoryId, appId) {
        if (actionProc.running)
            return root.warn("A default app change is still running");
        actionProc.actionLabel = "Set default app";
        actionProc.command = [root.binary, "set", String(categoryId), String(appId)];
        actionProc.running = true;
    }
}
