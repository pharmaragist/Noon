pragma ComponentBehavior: Bound

/*
- Umbriel backend. Streams full snapshots from `umbriel subscribe`
- (outputs, workspaces, windows, keyboard_layout) and dispatches via `umbriel msg`.
*/

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.common
import qs.common.utils

AbstractCompositor {
    id: root

    readonly property string socketPath: {
        const envSock = Quickshell.env("UMBRIEL_SOCKET");
        if (envSock)
            return envSock;
        const runtime = Quickshell.env("XDG_RUNTIME_DIR");
        const display = Quickshell.env("WAYLAND_DISPLAY");
        return (runtime && display) ? `${runtime}/umbriel-${display}.sock` : "";
    }

    readonly property var activeTop: ToplevelManager.activeToplevel
    readonly property var transformMap: ({
            "90": 1,
            "180": 2,
            "270": 3,
            "flipped": 4,
            "flipped-90": 5,
            "flipped-180": 6,
            "flipped-270": 7
        })

    default property QtObject data: QtObject {
        property var rawOutputs: []
        property var rawWorkspaces: []
        property var rawClients: []
        property var keyboardLayouts: ["English (US)"]
        property string currentKeyboardLayout: "English (US)"
        property bool layoutInitialized: false
    }

    readonly property var mappedWorkspaces: root.mapWorkspaces()
    readonly property var focusedWindow: root.windowList.find(w => w.focused) ?? null
    readonly property string focusedMonitorName: focusedWindow?.monitor
        ?? root.monitors.find(m => m.active)?.name
        ?? root.activeTop?.screen?.name
        ?? ""

    monitors: root.mapMonitors()
    windowList: root.mapClients()
    workspaces: mappedWorkspaces
    windowByAddress: root.mapByAddress(root.windowList)
    activeWorkspace: mappedWorkspaces.find(w => w.focused)
        ?? mappedWorkspaces.find(w => w.active)
        ?? ({ id: 1, name: "1" })
    focusedWorkspace: root.activeWorkspace
    focusedMonitor: root.monitorFor(root.focusedMonitorName) ?? (monitors.length ? monitors[0] : null)
    currentKeyboardLayout: data.currentKeyboardLayout
    keyboardLayouts: data.keyboardLayouts
    keyboardLayoutShortName: (data.currentKeyboardLayout || "").substring(0, 2).toUpperCase()
    availableAnimations: root.availableAnimationsModel.getArray("fileBaseName")

    readonly property FolderListModel availableAnimationsModel: FolderListModel {
        folder: Paths.standard.config + "/umbriel/core/animations/"
        nameFilters: ["*.toml"]
    }

    function parsed(line) {
        try {
            return JSON.parse(line);
        } catch (e) {
            return null;
        }
    }

    function msg(args) {
        Quickshell.execDetached(["umbriel", "msg", ...args]);
    }

    function dispatch(cmd) {
        if (!cmd)
            return;
        Quickshell.execDetached(["sh", "-c", "umbriel msg " + cmd]);
    }

    function switchKeyboardLayout() {
        msg(["keyboard-layout-next"]);
    }

    function setKeyboardLayout(idx) {
        const len = data.keyboardLayouts.length;
        if (len <= 1 || idx < 0 || idx >= len)
            return switchKeyboardLayout();
        const cur = data.keyboardLayouts.indexOf(data.currentKeyboardLayout);
        const steps = cur >= 0 ? (idx - cur + len) % len : 1;
        for (let i = 0; i < steps; i++)
            switchKeyboardLayout();
    }

    function focusWs(ws) {
        const s = String(ws).trim();
        if (!s)
            return;
        if (s === "special")
            return msg(["scratchpad-toggle"]);
        const rel = s.match(/^r?([+-]\d+)$/);
        if (rel)
            return msg([parseInt(rel[1], 10) > 0 ? "workspace-next" : "workspace-previous"]);
        const id = parseInt(s, 10);
        if (!isNaN(id) && String(id) === s && id > 0)
            return msg(["workspace-switch", "--index", String(id)]);
        msg(["workspace-switch", s]);
    }

    function monitorFor(screen) {
        const name = screen?.name ?? screen;
        const mons = root.monitors;
        return mons.find(m => m.name === name) ?? mons.find(m => m.active) ?? (mons.length ? mons[0] : null);
    }

    function windowForToplevel(t) {
        if (!t)
            return null;
        const wins = root.windowList;
        return wins.find(w => w.pid > 0 && w.pid === t.pid)
            ?? wins.find(w => w.class === t.appId && w.title === t.title)
            ?? null;
    }

    function focusWindow(address) {
        if (address)
            msg(["window-focus", String(address)]);
    }

    function moveWindowToWorkspace(address, ws) {
        if (!address || ws === undefined || ws === null)
            return;
        const s = String(ws).trim();
        const id = parseInt(s, 10);
        if (!isNaN(id) && String(id) === s && id > 0)
            msg(["window-move-to-workspace", "--window", String(address), "--index", String(id)]);
        else
            msg(["window-move-to-workspace", "--window", String(address), s]);
    }

    function moveWindowToTag(address, tag) {
        moveWindowToWorkspace(address, tag);
    }

    function closeWindow(address) {
        if (address)
            msg(["window-close", String(address)]);
    }

    function updateKeyboardLayout(payload) {
        const names = payload?.names;
        if (!Array.isArray(names) || names.length === 0)
            return;
        data.keyboardLayouts = names;
        const idx = payload.current_index ?? 0;
        data.currentKeyboardLayout = names[idx] ?? names[0] ?? "";
        data.layoutInitialized = true;
    }

    function mapMonitors() {
        return data.rawOutputs.filter(o => o.enabled !== false).map(o => {
            const ws = data.rawWorkspaces.find(w => w.id === o.active_workspace)
                ?? data.rawWorkspaces.find(w => w.output === o.name && w.active);
            const wsId = ws?.index ?? 1;
            const wsName = ws?.name ?? String(wsId);
            return {
                name: o.name ?? "",
                active: !!o.focused,
                x: o.position?.x ?? 0,
                y: o.position?.y ?? 0,
                width: o.logical_size?.width ?? 0,
                height: o.logical_size?.height ?? 0,
                scale: o.scale ?? 1,
                transform: typeof o.transform === "number" ? o.transform : (root.transformMap[o.transform] ?? 0),
                activeWorkspace: {
                    id: wsId,
                    name: wsName
                }
            };
        });
    }

    function mapWorkspaces() {
        return [...data.rawWorkspaces]
            .sort((a, b) => (a.index ?? 0) - (b.index ?? 0))
            .map(w => ({
                id: w.index ?? w.id,
                rawId: w.id,
                name: String(w.name ?? w.index ?? w.id),
                monitor: w.output ?? "",
                layout: w.layout ?? "",
                windows: w.window_count ?? 0,
                occupied: !!(w.occupied ?? (w.window_count > 0)),
                active: !!w.active,
                focused: !!w.focused,
                urgent: !!w.urgent
            }));
    }

    function mapClients() {
        const wsById = new Map();
        for (const w of data.rawWorkspaces)
            wsById.set(w.id, w);

        return data.rawClients.map(c => {
            const ws = wsById.get(c.workspace);
            return {
                address: String(c.id),
                pid: c.pid ?? -1,
                workspace: {
                    id: ws?.index ?? 1,
                    name: String(ws?.name ?? c.workspace ?? "")
                },
                class: c.app_id ?? "",
                title: c.title ?? "",
                monitor: c.output ?? "",
                at: [c.x ?? 0, c.y ?? 0],
                size: [c.w ?? 0, c.h ?? 0],
                mapped: !!c.visible && !c.minimized,
                floating: !!c.floating,
                fullscreen: !!c.fullscreen,
                maximized: !!c.maximized,
                focused: !!c.active,
                xwayland: !!c.xwayland
            };
        });
    }

    function mapByAddress(windows) {
        const byAddress = {};
        for (const w of windows)
            byAddress[w.address] = w;
        return byAddress;
    }

    function handleEvent(line) {
        const msg = root.parsed(line);
        if (!msg)
            return;
        if (msg.err) {
            console.warn("Umbriel IPC error:", msg.err);
            return;
        }
        switch (msg.event) {
        case "outputs":
            data.rawOutputs = msg.data ?? [];
            break;
        case "workspaces":
            data.rawWorkspaces = msg.data ?? [];
            break;
        case "windows":
            data.rawClients = msg.data ?? [];
            break;
        case "keyboard_layout":
            root.updateKeyboardLayout(msg.data);
            break;
        }
    }

    Process {
        id: subscribeProc
        command: ["umbriel", "subscribe", "outputs,workspaces,windows,keyboard_layout"]
        running: true
        stdout: SplitParser {
            onRead: line => root.handleEvent(line)
        }
        stderr: SplitParser {
            onRead: line => console.warn("Umbriel subscribe:", line)
        }
    }


    function action(name) {
        const map = {
            toggle_float: ["umbriel", "msg", "window-toggle-floating"],
            toggle_maximize: ["umbriel", "msg", "window-toggle-maximize"],
            toggle_fullscreen: ["umbriel", "msg", "window-toggle-fullscreen"],
            center_window: ["umbriel", "msg", "window-center"],
            toggle_pin: ["umbriel", "msg", "window-toggle-pinned"],
            toggle_scratchpad: ["umbriel", "msg", "window-toggle-scratchpad"],
            close_window: ["umbriel", "msg", "window-close"],
            overview: ["umbriel", "msg", "overview-toggle"],
            overview_spread: ["umbriel", "msg", "overview-toggle", "spread"],
            ws_prev: ["umbriel", "msg", "workspace-previous"],
            ws_next: ["umbriel", "msg", "workspace-next"],
            move_ws_prev: ["umbriel", "msg", "window-move-to-workspace-previous"],
            move_ws_next: ["umbriel", "msg", "window-move-to-workspace-next"],
            swap_left: ["umbriel", "msg", "window-swap-left"],
            swap_right: ["umbriel", "msg", "window-swap-right"],
            consume_or_expel: ["umbriel", "msg", "window-consume-or-expel-left"],
            cycle_extent: ["umbriel", "msg", "window-cycle-primary-extent"],
            show_desktop: ["umbriel", "msg", "workspace-toggle-show-desktop"]
        };
        if (map[name]) Quickshell.execDetached(map[name]);
    }

    Timer {
        interval: 2000
        running: !subscribeProc.running
        repeat: true
        onTriggered: subscribeProc.running = true
    }
}
