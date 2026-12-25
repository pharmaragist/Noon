pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.common
import qs.common.widgets
import qs.common.utils
import qs.common.functions
import qs.services

Singleton {
    id: root

    property var detachedContent: []
    property var enabledCategories: []
    property var registry: ({})

    readonly property QtObject sizes: Sizes.sidebar
    readonly property var contentOptions: Mem.options.sidebar.content

    readonly property var shellReg: ({
        // Main categories
        "Apps": {
            icon: "rocket",
            activeIcon: "rocket_launch",
            shell: "main",
            componentPath: "apps/Apps",
            expandable: true,
            searchable: true,
            shape: "Ghostish",
            enabled: contentOptions.apps
        },
        "ScreenTime": {
            icon: "supervisor_account",
            activeIcon: "person",
            componentPath: "etc/ScreenTime",
            enabled: contentOptions.screenTime
        },
        "AI": {
            icon: "cognition",
            activeIcon: "cognition_2",
            componentPath: "apis/AiChat",
            expandable: true,
            detachable: true,
            shape: "PixelCircle",
            enabled: contentOptions.apis
        },
        "Notifs": {
            icon: "notifications",
            activeIcon: "notifications_active",
            shell: "main",
            padding: 0,
            componentPath: "notifs/Notifs",
            enabled: contentOptions.notifs
        },
        "Walls": {
            icon: "gallery_thumbnail",
            activeIcon: "image",
            componentPath: "wallpapers/WallpaperSelector",
            expandable: true,
            expandSize: sizes.threeQuarter,
            searchable: true,
            shape: "Ghostish",
            enabled: contentOptions.wallpapers
        },
        "Tasks": {
            icon: "task_alt",
            activeIcon: "add_task",
            componentPath: "tasks/Todo",
            shape: "Clover8Leaf",
            enabled: true
        },
        "Notes": {
            icon: "stylus",
            activeIcon: "stylus_note",
            componentPath: "notes/Notes",
            expandable: true,
            detachable: true,
            shape: "Slanted",
            enabled: contentOptions.notes
        },
        "Beats": {
            icon: "music_note",
            activeIcon: "music_cast",
            shell: "main",
            componentPath: "beats/Beats",
            navRailMode: "sharp",
            detachable: true,
            immersiveId: "beats/Beats",
            shape: "Bun",
            padding: 0,
            enabled: contentOptions.beats,
            colors: MediaPlayerService?.colors
        },
        "History": {
            icon: "content_paste",
            activeIcon: "inventory",
            shell: "main",
            componentPath: "etc/History",
            expandable: true,
            searchable: true,
            lazy: false,
            shape: "Ghostish",
            stealth: !contentOptions.history
        },
        "Shelf": {
            icon: "shelves",
            activeIcon: "book_ribbon",
            componentPath: "shelf/Shelf",
            enabled: contentOptions.shelf
        },
        "Sounds": {
            icon: "graphic_eq",
            componentPath: "sounds/Sounds",
            detachable: true,
            shape: "Gem",
            enabled: contentOptions.sounds
        },
        "Timers": {
            icon: "timer",
            componentPath: "timers/Timers",
            detachable: true,
            shape: "Cookie4Sided",
            enabled: contentOptions.timers
        },
        "Tweaks": {
            icon: "settings",
            activeIcon: "settings_heart",
            shell: "main",
            componentPath: "settings/Tweaks",
            searchable: true,
            shape: "Ghostish",
            enabled: contentOptions.tweaks
        },
        "View": {
            icon: "workspaces",
            componentPath: "view/Overview",
            stealth: !contentOptions.overview
        },
        "Session": {
            lazy: false,
            icon: "power_settings_new",
            componentPath: "etc/Session",
            baseSize: sizes.session,
            enabled: contentOptions.session
        },
        "Plugins": {
            app: "Store",
            icon: "extension",
            componentPath: "plugins/Plugins",
            shape: "PixelTriangle"
        },

        // Stealth / utility categories
        "DMenu": {
            icon: "dashboard",
            componentPath: "etc/DMenu",
            searchable: true,
            stealth: true
        },
        "Hints": {
            componentPath: "etc/HintsLoader",
            shape: "Clover8Leaf",
            stealth: true
        },
        "Bars": {
            componentPath: "etc/BarSwitcher",
            shape: "Ghostish",
            searchable: true,
            shell: "main",
            stealth: true
        },
        "TaskManager": {
            icon: "memory",
            searchable: true,
            componentPath: "etc/TaskManager",
            stealth: true
        },
        "Widgets": {
            icon: "ripples",
            componentPath: "widgets/Widgets",
            stealth: true
        },
        "Cast": {
            componentPath: "cast/Cast",
            stealth: true
        },
        "Auth": {
            componentPath: "etc/Polkit",
            stealth: true
        },
        "Xdg": {
            componentPath: "etc/Xdg",
            stealth: true
        },
        "Packages": {
            componentPath: "etc/Packages",
            stealth: true
        }
    })

    function _get(id) {
        return registry[id];
    }

    function rebuildAll() {
        registry = Object.assign({}, shellReg, PluginsManager.sidebarPlugins);
        enabledCategories = Object.keys(registry).filter(key => {
            const item = registry[key];
            return (item.enabled ?? true) && !item.stealth && (!item.shell || item.shell === Mem.options.desktop.shell.mode);
        });
    }

    onShellRegChanged: rebuildAll()
    Component.onCompleted: rebuildAll()

    function getPadding(id) {
        return _get(id)?.padding ?? Padding.huge;
    }

    function getColors(id) {
        return _get(id)?.colors ?? Colors;
    }

    function getShape(id) {
        return MaterialShape.Shape[_get(id)?.shape || ""];
    }

    function getIcon(id, active = false) {
        const c = _get(id);
        return (active && c?.activeIcon) ? c.activeIcon : c?.icon;
    }

    function getComponentPath(id, immersed) {
        const c = _get(id);
        if (!c)
            return "";
        const useImmersive = immersed && isImmersive(id);
        if (c.isPlugin)
            return useImmersive ? c.immersiveId + ".qml" : c.entry;
        return (useImmersive ? "immersive/" + c.immersiveId : "components/" + c.componentPath) + ".qml";
    }

    function isLazy(id) {
        return _get(id)?.lazy ?? true;
    }

    function isSearchable(id) {
        return !!_get(id)?.searchable;
    }

    function isDetachable(id) {
        const c = _get(id);
        return !!(c?.detachable || c?.app);
    }

    function isAsync(id) {
        return !!_get(id)?.async;
    }

    function isExpandable(id) {
        return !!_get(id)?.expandable;
    }

    function isStealth(id) {
        return !!_get(id)?.stealth;
    }

    function isDetached(id) {
        return root.detachedContent.includes(id);
    }

    function isImmersive(id) {
        return !!_get(id)?.immersiveId;
    }

    function currentSize(barMode, expanded, id) {
        const c = _get(id);
        if (barMode || !c)
            return sizes.bar;
        if (expanded && c.expandable)
            return c.expandSize ?? sizes.half;
        return c.baseSize ?? sizes.quarter;
    }

    function _navigate(id, step) {
        const v = enabledCategories;
        if (!v.length)
            return "";
        const i = v.indexOf(id);
        return i >= 0 ? v[(i + step + v.length) % v.length] : v[0];
    }

    function getNextEnabledCategory(id) {
        return _navigate(id, 1);
    }

    function getPreviousEnabledCategory(id) {
        return _navigate(id, -1);
    }
}
