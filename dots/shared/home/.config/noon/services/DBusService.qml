pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Noon.DBus
import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property bool registered: shellBus.registered
    readonly property var handlers: ({
        "Toast": args => NoonUtils.toast({
            id: 99,
            title: args[0] ?? "Noon",
            message: args[1] ?? "",
            icon: args[2] ?? "notifications",
            status: args[3] ?? "info"
        }),
        "SetWallpaper": args => { if (args[0]) WallpaperService.applyWallpaper(args[0]); },
        "RandomWallpaper": () => WallpaperService.applyRandomWallpaper(),
        "ToggleMode": () => WallpaperService.toggleShellMode(),
        "SetMode": args => { if (args[0]) WallpaperService.setShellMode(args[0]); },
        "SetScheme": args => { if (args[0]) WallpaperService.updateScheme(args[0]); },
        "SetAccent": args => { if (args[0]) WallpaperService.changeAccentColor(args[0]); },
        "PickAccent": () => WallpaperService.pickAccentColor()
    })

    signal received(string method, var args)

    DBusService {
        id: shellBus
        service: "org.noon.Shell"
        path: "/Shell"

        onCalled: (method, args) => {
            root.received(method, args);
            const fn = root.handlers[method];
            if (fn)
                fn(args);
        }
    }

    DBusService {
        id: plasmaCompat
        service: "org.kde.plasmashell"
        path: "/PlasmaShell"
        iface: "org.kde.PlasmaShell"

        onCalled: (method, args) => {
            if (method === "evaluateScript") {
                const match = String(args[0] ?? "").match(/writeConfig\("Image",\s*"([^"]+)"\)/);
                if (match?.[1]) {
                    const url = match[1].startsWith("file://") ? match[1] : "file://" + match[1];
                    WallpaperService.applyWallpaper(url);
                }
                reply("");
            } else if (method === "setWallpaper") {
                const target = args[2] || args[1]?.Image || args[0];
                if (target)
                    WallpaperService.applyWallpaper(target.startsWith("file://") ? target : "file://" + target);
                reply("");
            }
        }
    }

    Connections {
        target: WallpaperService

        function onCurrentWallpaperChanged() {
            shellBus.emitSignal("WallpaperChanged", [WallpaperService.clean(WallpaperService.currentWallpaper)]);
        }

        function onPaletteKeyChanged() {
            const l = WallpaperService.looks;
            shellBus.emitSignal("ThemeChanged", [l.mode ?? "", l.scheme ?? "", l.extractedColor ?? ""]);
        }
    }
}
