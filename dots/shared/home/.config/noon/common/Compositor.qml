pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

import qs.data
import qs.services

import qs.common
import qs.common.widgets
import qs.common.utils
import "compositors"

Singleton {
    id: root

    readonly property string desktopEnv: ((Quickshell.env("XDG_CURRENT_DESKTOP") ?? "") + ":" + (Quickshell.env("XDG_SESSION_DESKTOP") ?? "")).toLowerCase()

    readonly property var allCompositors: [
        {
            name: "hyprland",
            signature: "HYPRLAND_INSTANCE_SIGNATURE",
            protocol: "Hyprland",
            command: "Hyprland",
            icon: Paths.assets + "/icons/hyprland-symbolic.svg",
            layouts: ["master", "dwindle", "scrolling", "monocole"],
            config: ({
                    "source": "compositors/templates/hyprland.lua",
                    "target": Paths.standard.config + "/hypr/variables.lua"
                })
        },
        {
            name: "mango",
            signature: "MANGO_INSTANCE_SIGNATURE",
            protocol: "Mango",
            command: "mango",
            icon: Paths.assets + "/icons/mango-symbolic.svg",
            layouts: ["master", "dwindle", "scroller", "monocole"],
            config: ({
                    "source": "compositors/templates/mango.toml",
                    "target": Paths.standard.config + "/mango/variables.toml"
                })
        },
        {
            name: "umbriel",
            signature: "UMBRIEL_SOCKET",
            protocol: "Umbriel",
            command: "umbriel",
            icon: Paths.assets + "/icons/umbriel-symbolic.svg",
            layouts: ["scrolling", "dwindle", "master", "stacking"],
            config: ({
                    "source": "compositors/templates/umbriel.toml",
                    "target": Paths.standard.config + "/umbriel/variables.toml"
                })
        },
        {
            name: "niri",
            signature: "NIRI_SOCKET",
            protocol: "Niri",
            command: "niri",
            icon: Paths.assets + "/icons/niri-symbolic.svg",
            layouts: null,
            config: ({
                    "source": "compositors/templates/niri.kdl",
                    "target": Paths.standard.config + "/niri/variables.kdl"
                })
        }
    ]

    function isSessionActive(wm) {
        if ((Quickshell.env(wm.signature ?? "") ?? "") !== "")
            return true;
        return root.desktopEnv.split(":").includes(wm.name);
    }

    readonly property var currentInfo: allCompositors.find(wm => root.isSessionActive(wm)) ?? ({})
    readonly property var compositors: allCompositors.filter(i => {
        return Mem.store.misc.systemCommands.indexOf(i.command) !== -1;
    })

    readonly property bool isHyprland: currentInfo.name === "hyprland"
    readonly property bool isMango: currentInfo.name === "mango"
    readonly property bool isNiri: currentInfo.name === "niri"
    readonly property bool isUmbriel: currentInfo.name === "umbriel"

    readonly property var protocol: _loader?._item ?? null
    readonly property string currentEnv: Mem.env.COMPOSITOR

    onCurrentEnvChanged: if (currentEnv && currentInfo.command && currentEnv !== currentInfo.command) {
        NoonUtils.requestDialog("assure", {
            title: "Switch Session to " + currentEnv,
            description: "For changes to take Effect",
            acceptText: "Accept",
            onAccepted: () => {
                NoonUtils.inlineStdProc([Paths.scripts.killSession]);
            },
            onCanceled: () => {
                if (currentInfo && currentInfo.command)
                    Mem.env.COMPOSITOR = currentInfo.command;
            }
        });
    }

    StyledLoader {
        id: _loader
        active: !!root.currentInfo.protocol
        source: root.currentInfo.protocol ? (Qt.resolvedUrl("compositors/") + root.currentInfo.protocol + ".qml") : ""
        onLoaded: Mem.env.COMPOSITOR = root.currentInfo.command
    }

    onCurrentKeyboardLayoutChanged: if (!!protocol && !!currentKeyboardLayout && keyboardLayouts.length > 0) {
        Globals.main.beam.show = true;
        Globals.main.beam.reason = "kb";
    }

    readonly property var monitors: protocol?.monitors ?? []
    readonly property var windowList: protocol?.windowList ?? []
    readonly property var workspaces: protocol?.workspaces ?? []
    readonly property var windowByAddress: protocol?.windowByAddress ?? ({})
    readonly property var activeWorkspace: protocol?.activeWorkspace ?? null
    readonly property var focusedWorkspace: protocol?.focusedWorkspace ?? null
    readonly property var focusedMonitor: protocol?.focusedMonitor ?? null
    readonly property var currentKeyboardLayout: protocol?.currentKeyboardLayout ?? ""
    readonly property var keyboardLayouts: protocol?.keyboardLayouts ?? []
    readonly property var keyboardLayoutShortName: protocol?.keyboardLayoutShortName ?? ""
    readonly property var availableAnimations: protocol?.availableAnimations ?? []
    readonly property bool overviewOpen: isNiri ? (protocol?.data?.overviewOpen ?? false) : false

    readonly property IdleMonitor idleMonitor: IdleMonitor {
        timeout: Mem.options.services.idle.timeOut
        respectInhibitors: true
        onIsIdleChanged: {
            if (this.isIdle && !Mem.options.services.idle.inhibit && !(Globals.topLevel?.fullscreen ?? false))
                Globals.main.locked = true;
        }
    }
    LiveConfigManager {
        enabled: !!root.protocol && Mem.ready
        source: root.currentInfo.config?.source ? Paths.methods.trim(Qt.resolvedUrl(root.currentInfo.config.source)) : ""
        target: root.currentInfo.config?.target ?? ""
    }
    BatchBinding {
        enabled: root.isHyprland
        target: Mem.wm
        data: ({
                "bar_location": () => BarData.position,
                "bar_width": () => BarData.currentBarExclusiveSize,
                "terminal_opacity": () => Mem.env.TERMINAL_OPACITY
            })
    }

    function switchKeyboardLayout() {
        protocol?.switchKeyboardLayout();
    }

    function setKeyboardLayoutByIndex(idx) {
        protocol?.setKeyboardLayout(idx);
    }

    function focusWs(ws) {
        protocol?.focusWs(ws);
    }

    function monitorFor(screen) {
        return protocol ? protocol.monitorFor(screen) : null;
    }

    function dispatch(cmd) {
        protocol?.dispatch(cmd);
    }

    function windowForToplevel(t) {
        return protocol ? protocol.windowForToplevel(t) : null;
    }

    function focusWindow(address) {
        protocol?.focusWindow(address);
    }

    function moveWindowToTag(address, tag) {
        protocol?.moveWindowToTag(address, tag);
    }

    function closeWindow(address) {
        protocol?.closeWindow(address);
    }

    function action(name) {
        protocol?.action(name);
    }
}
