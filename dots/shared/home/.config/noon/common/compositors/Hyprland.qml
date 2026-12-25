pragma ComponentBehavior: Bound

/*
- Hyprland backend. Global named/numbered workspaces with special scratchpads,
- custom Hyprland Lua dispatchers (`hl.dsp.*`), animations, and native IPC via
- Quickshell.Hyprland. `lastIpcObject` is an initial snapshot, so reactive QML
- properties take priority and raw IPC events trigger workspace/monitor refreshes.
*/

import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.data
import qs.common
import qs.common.utils

AbstractCompositor {
    id: root

    property string keyboardLayout: ""
    property var keyboardLayoutNames: []

    monitors: root.mapMonitors()
    windowList: root.mapWindows()
    workspaces: root.mapWorkspaces()
    windowByAddress: root.mapByAddress(root.windowList)
    activeWorkspace: root.mapActiveWorkspace()
    focusedWorkspace: Hyprland.focusedWorkspace ?? null
    focusedMonitor: root.monitorFor(Hyprland.focusedMonitor?.name ?? "")
    currentKeyboardLayout: root.keyboardLayout
    keyboardLayouts: root.keyboardLayoutNames
    keyboardLayoutShortName: (root.keyboardLayout || "").substring(0, 2).toUpperCase()
    availableAnimations: root.availableAnimationsModel.getArray("fileBaseName")

    function makeWs(ws) {
        if (!ws)
            return {
                id: 1,
                name: "1"
            };
        return {
            id: ws.id,
            name: ws.name ?? String(ws.id)
        };
    }

    function mapMonitors() {
        return (Hyprland.monitors?.values ?? []).map(m => {
            const o = Object.assign({}, m.lastIpcObject ?? {});
            o.name = m.name ?? o.name ?? "";
            o.focused = m.focused ?? o.focused ?? false;
            o.active = o.focused;
            o.activeWorkspace = root.makeWs(m.activeWorkspace ?? o.activeWorkspace);
            return o;
        });
    }

    function mapWorkspaces() {
        const focusedId = Hyprland.focusedWorkspace?.id ?? -1;
        const activeIds = new Set((Hyprland.monitors?.values ?? []).map(m => m.activeWorkspace?.id).filter(id => id !== undefined && id !== null));

        return (Hyprland.workspaces?.values ?? []).map(w => {
            const o = Object.assign({}, w.lastIpcObject ?? {});
            o.id = w.id ?? o.id;
            o.name = w.name ?? o.name ?? String(o.id ?? "");
            o.monitor = w.monitor?.name ?? o.monitor ?? "";
            o.focused = w.focused ?? (o.id === focusedId);
            o.active = w.active ?? activeIds.has(o.id);
            return o;
        });
    }

    function mapWindows() {
        return (Hyprland.toplevels?.values ?? []).map(t => {
            const o = Object.assign({}, t.lastIpcObject ?? {});
            const address = String(o.address ?? "");
            o.address = address.startsWith("0x") ? address : `0x${address}`;
            o.class = o.class ?? t.wayland?.appId ?? "";
            o.title = o.title ?? t.title ?? "";
            o.focused = t.activated ?? o.focused ?? false;
            o.urgent = t.urgent ?? o.urgent ?? false;
            return o;
        });
    }

    function mapByAddress(windows) {
        const byAddress = {};
        for (const w of windows)
            byAddress[w.address] = w;
        return byAddress;
    }

    function mapActiveWorkspace() {
        const focused = Hyprland.focusedWorkspace ?? Hyprland.focusedMonitor?.activeWorkspace;
        if (!focused)
            return null;
        const o = Object.assign({}, focused.lastIpcObject ?? {});
        o.id = focused.id ?? o.id;
        o.name = focused.name ?? o.name ?? String(o.id ?? "");
        o.monitor = focused.monitor?.name ?? o.monitor ?? "";
        o.focused = true;
        o.active = true;
        return o;
    }

    function refreshKeyboardLayout() {
        keyboardLayoutProc.running = false;
        Qt.callLater(() => keyboardLayoutProc.running = true);
    }

    readonly property FolderListModel availableAnimationsModel: FolderListModel {
        folder: Paths.standard.config + "/hypr/core/animations/"
        nameFilters: ["*.lua"]
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            const name = event?.name ?? "";
            if (name === "activelayout" || name === "configreloaded") {
                root.refreshKeyboardLayout();
            } else if (name === "workspace" || name === "workspacev2" || name === "focusedmon" || name === "focusedmonv2" || name === "activespecial" || name === "activespecialv2") {
                Hyprland.refreshWorkspaces();
                Hyprland.refreshMonitors();
            }
        }
    }

    function switchKeyboardLayout() {
        Hyprland.dispatch("switchxkblayout current next");
    }

    function focusWs(ws) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${ws} })`);
    }

    function monitorFor(screen) {
        const name = screen?.name ?? screen;
        const mons = root.monitors;
        return mons.find(m => m.name === name) ?? mons.find(m => m.focused) ?? (mons.length ? mons[0] : null);
    }

    function dispatch(cmd) {
        Hyprland.dispatch(cmd);
    }

    function windowForToplevel(t) {
        if (!t?.HyprlandToplevel)
            return null;
        return windowByAddress[`0x${t.HyprlandToplevel.address}`] ?? root.windowList.find(w => w.class === t.appId && w.title === t.title) ?? null;
    }

    function focusWindow(address) {
        if (address)
            Hyprland.dispatch(`hl.dsp.exec_raw("focuswindow address:${address}")`);
    }

    function moveWindowToTag(address, tag) {
        if (address) {
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${tag}, window = "address:${address}", silent = true })`);
        }
    }

    function closeWindow(address) {
        if (address)
            Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${address}" })`);
    }

    Process {
        id: keyboardLayoutProc
        running: true
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                let devices;
                try {
                    devices = JSON.parse(text);
                } catch (error) {
                    return;
                }
                const keyboards = devices?.keyboards ?? [];
                const keyboard = keyboards.find(k => k.main) ?? keyboards[0];
                if (!keyboard)
                    return;
                root.keyboardLayout = keyboard.active_keymap ?? "";
                root.keyboardLayoutNames = String(keyboard.layout ?? "").split(",").map(name => name.trim()).filter(name => name.length > 0);
            }
        }
    }

    function action(name) {
        if (name === "overview" || name === "overview_spread") {
            Ipc.call(["noon", "toggle_expose"]);
            return;
        }
        const map = {
            toggle_float: ["hyprctl", "dispatch", "togglefloating"],
            toggle_maximize: ["hyprctl", "dispatch", "fullscreen", "1"],
            toggle_fullscreen: ["hyprctl", "dispatch", "fullscreen", "0"],
            center_window: ["hyprctl", "dispatch", "centerwindow"],
            toggle_pin: ["hyprctl", "dispatch", "pin"],
            toggle_scratchpad: ["hyprctl", "dispatch", "togglespecialworkspace"],
            close_window: ["hyprctl", "dispatch", "killactive"],
            ws_prev: ["hyprctl", "dispatch", "workspace", "e-1"],
            ws_next: ["hyprctl", "dispatch", "workspace", "e+1"],
            move_ws_prev: ["hyprctl", "dispatch", "movetoworkspace", "e-1"],
            move_ws_next: ["hyprctl", "dispatch", "movetoworkspace", "e+1"],
            swap_left: ["hyprctl", "dispatch", "swapwindow", "l"],
            swap_right: ["hyprctl", "dispatch", "swapwindow", "r"],
            consume_or_expel: ["hyprctl", "dispatch", "togglesplit"],
            cycle_extent: ["hyprctl", "dispatch", "layoutmsg", "orientationnext"],
            show_desktop: ["hyprctl", "dispatch", "togglespecialworkspace", "minimized"]
        };
        if (map[name]) Quickshell.execDetached(map[name]);
    }
}
