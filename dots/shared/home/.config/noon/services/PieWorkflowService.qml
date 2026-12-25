pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils
import qs.common.functions
import "PieKeyMap.js" as KeyMap

Singleton {
    id: root

    property bool running: false
    property var _queue: []
    property int _stepIndex: 0

    function getMenu(menuId) {
        const menus = Mem.pie?.menus ?? [];
        let target = menuId || "default";

        // Context-aware menu resolution ("auto" matches focused app's matchApp substring)
        let base = null;
        if (target === "auto") {
            const focusedApp = String(Globals.topLevel?.appId ?? "").toLowerCase();
            if (focusedApp) {
                for (let i = 0; i < menus.length; ++i) {
                    const m = menus[i];
                    if (m?.matchApp && focusedApp.includes(String(m.matchApp).toLowerCase())) {
                        base = m;
                        break;
                    }
                }
            }
            target = "default";
        }
        if (!base) {
            for (let i = 0; i < menus.length; ++i) {
                if (menus[i]?.id === target) {
                    base = menus[i];
                    break;
                }
            }
        }
        if (!base && menus.length > 0)
            base = menus[0];
        if (!base)
            return null;

        const items = [];
        const src = base.items ?? [];
        for (let i = 0; i < src.length; ++i) {
            const it = src[i];
            if (it?.source === "windows") {
                const winChildren = _buildWindowsChildren();
                if (winChildren.length > 0) {
                    items.push(Object.assign({}, it, { type: "submenu", children: winChildren }));
                }
            } else {
                items.push(it);
            }
        }

        // Only auto-append Beam Bookmarks & Tools on the default menu (or if explicitly enabled)
        if (base.id !== "default" && !base.includeQuickActions) {
            return {
                id: base.id,
                name: base.name,
                positionMode: base.positionMode,
                items: items
            };
        }

        // Dynamic Bookmarks wedge from Beam quickActionsBookmarks + Firefox bookmarks
        const bmChildren = [];
        const quickUrls = Mem.options?.beam?.content?.quickActionsBookmarks ?? [];
        for (let i = 0; i < quickUrls.length; ++i) {
            const u = String(quickUrls[i] ?? "");
            if (!u) continue;
            bmChildren.push({
                id: "bm-q-" + i,
                label: TextUtils.getDomain(u),
                icon: "public",
                url: u,
                type: "workflow",
                actions: [
                    { type: "close_menu" },
                    { type: "open_uri", uri: u }
                ]
            });
        }
        const ff = Mem.states?.services?.bookmarks?.firefoxBookmarks ?? [];
        for (let i = 0; i < Math.min(ff.length, 6); ++i) {
            const obj = ff[i];
            if (!obj?.url) continue;
            bmChildren.push({
                id: "bm-ff-" + i,
                label: obj.title || TextUtils.getDomain(obj.url),
                icon: "bookmark",
                url: obj.url,
                type: "workflow",
                actions: [
                    { type: "close_menu" },
                    { type: "open_uri", uri: obj.url }
                ]
            });
        }
        if (bmChildren.length > 0) {
            items.push({
                id: "bookmarks",
                label: "Bookmarks",
                icon: "bookmarks",
                quickKey: "b",
                type: "submenu",
                children: bmChildren
            });
        }

        // Dynamic Quick Tools from Beam quickActionsTools
        const customTools = Mem.options?.beam?.content?.quickActionsTools ?? [];
        if (customTools.length > 0) {
            const toolChildren = [];
            for (let i = 0; i < customTools.length; ++i) {
                const t = customTools[i];
                if (!t) continue;
                toolChildren.push({
                    id: "tool-" + i,
                    label: t.name ?? "Tool",
                    icon: t.icon ?? "build",
                    type: "workflow",
                    actions: [
                        { type: "close_menu" },
                        { type: "exec", cmd: t.action }
                    ]
                });
            }
            if (toolChildren.length > 0) {
                items.push({
                    id: "quick-tools",
                    label: "Tools",
                    icon: "build",
                    quickKey: "k",
                    type: "submenu",
                    children: toolChildren
                });
            }
        }

        return {
            id: base.id,
            name: base.name,
            positionMode: base.positionMode,
            items: items
        };
    }

    function runWorkflow(actions) {
        if (!actions?.length)
            return;
        cancel();
        const expanded = [];
        for (const step of actions) {
            if (!step?.type)
                continue;
            if (step.type === "macro") {
                if (step.text)
                    expanded.push({ type: "_type", text: step.text });
                const sub = step.steps ?? [];
                for (let j = 0; j < sub.length; ++j) {
                    expanded.push({ type: "key_combo", keys: sub[j] });
                    if (j < sub.length - 1)
                        expanded.push({ type: "delay", ms: step.intervalMs ?? 25 });
                }
            } else {
                expanded.push(step);
            }
        }
        if (!expanded.length)
            return;
        _queue = expanded;
        _stepIndex = 0;
        running = true;
        _next();
    }

    function cancel() {
        _timer.stop();
        _queue = [];
        _stepIndex = 0;
        running = false;
    }

    function _schedule(ms) {
        if (!running)
            return;
        if (ms > 0) {
            _timer.interval = ms;
            _timer.restart();
        } else {
            Qt.callLater(_next);
        }
    }

    function _next() {
        if (!running || _stepIndex >= _queue.length) {
            cancel();
            return;
        }
        const step = _queue[_stepIndex++];
        const b = Mem.pie?.behavior;

        switch (step.type) {
        case "close_menu":
            Globals.main.pie.show = false;
            _schedule(step.settleMs ?? b?.postCloseDelayMs ?? 55);
            return;
        case "delay":
            _schedule(Math.max(0, step.ms ?? 50));
            return;
        case "key_combo":
            {
                const args = KeyMap.comboToArgs(step.keys);
                if (!args.length) { _schedule(0); return; }
                _ydotool(["ydotool", "key", ...args]);
                return;
            }
        case "_type":
            _ydotool(["ydotool", "type", "--", String(step.text ?? "")]);
            return;
        case "focus_window":
            _focusApp(step.app ?? step.className ?? step.title ?? "");
            _schedule(step.settleMs ?? b?.postFocusDelayMs ?? 80);
            return;
        case "focus_address":
            if (step.address !== undefined)
                Compositor.focusWindow(step.address);
            _schedule(step.settleMs ?? b?.postFocusDelayMs ?? 60);
            return;
        case "noon_ipc":
            if (step.args && step.args.length)
                Ipc.call(Array.from(step.args));
            _schedule(step.delayMs ?? 0);
            return;
        case "exec":
            if (typeof step.cmd === "string" && step.cmd.length) {
                Quickshell.execDetached(["bash", "-c", step.cmd]);
            } else if (step.cmd && step.cmd.length) {
                const argv = [];
                for (let i = 0; i < step.cmd.length; ++i)
                    argv.push(String(step.cmd[i]));
                Quickshell.execDetached(argv);
            }
            _schedule(step.delayMs ?? 0);
            return;
        case "compositor_action":
            Compositor.action(String(step.action ?? ""));
            _schedule(step.delayMs ?? 0);
            return;
        case "open_uri":
            if (step.uri)
                NoonUtils.open(String(step.uri));
            _schedule(step.delayMs ?? 0);
            return;
        default:
            _schedule(0);
        }
    }

    function _buildWindowsChildren() {
        const wins = Compositor.windowList ?? [];
        const out = [];
        for (let i = 0; i < Math.min(wins.length, 8); ++i) {
            const w = wins[i];
            if (!w || w.address === undefined) continue;
            const title = String(w.title || w.class || w.appId || "Window");
            out.push({
                id: "win-focus-" + i,
                label: title,
                icon: "web_asset",
                type: "workflow",
                actions: [
                    { type: "close_menu" },
                    { type: "focus_address", address: w.address }
                ]
            });
        }
        return out;
    }

    function _focusApp(query) {
        const needle = String(query ?? "").toLowerCase().trim();
        if (!needle)
            return;
        const wins = Compositor.windowList ?? [];
        for (let i = 0; i < wins.length; ++i) {
            const w = wins[i];
            const cls = String(w?.class ?? w?.appId ?? w?.app_id ?? "").toLowerCase();
            const title = String(w?.title ?? "").toLowerCase();
            if ((cls.includes(needle) || title.includes(needle)) && w?.address !== undefined) {
                Compositor.focusWindow(w.address);
                return;
            }
        }
    }

    function _ydotool(cmd) {
        _proc.running = false;
        _proc.command = cmd;
        _proc.running = true;
    }

    Timer {
        id: _timer
        repeat: false
        onTriggered: root._next()
    }

    Process {
        id: _proc
        running: false
        onExited: code => {
            if (code !== 0) {
                NoonUtils.toast({
                    id: 941,
                    title: "Pie Workflow",
                    content: "ydotool failed (is ydotoold running?)",
                    status: "error",
                    icon: "keyboard"
                });
                root.cancel();
                return;
            }
            root._schedule(15);
        }
    }
}
