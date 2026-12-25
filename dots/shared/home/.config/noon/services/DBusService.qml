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
    property int _portalCounter: 0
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

    function pickFiles(opts, onAccepted, onCancelled) {
        const token = "noon_" + Date.now() + "_" + (++root._portalCounter);
        const options = {
            handle_token: token,
            multiple: !!opts?.multiple,
            directory: !!opts?.directory
        };
        if (opts?.acceptLabel)
            options.accept_label = String(opts.acceptLabel);
        if (opts?.filters?.length)
            options.filters = {
                dbusType: "a(sa(us))",
                value: opts.filters
            };
        const title = String(opts?.title ?? "Select files");
        portal.call("OpenFile", ["", title, options], handlePath => {
            if (!handlePath) {
                onCancelled?.();
                return;
            }
            const req = portalRequestComp.createObject(root, {
                path: String(handlePath)
            });
            if (!req) {
                onCancelled?.();
                return;
            }
            let done = false;
            req.signalReceived.connect((name, args) => {
                if (done || name !== "Response")
                    return;
                done = true;
                Qt.callLater(() => req.destroy());
                const code = args?.[0] ?? 1;
                const uris = args?.[1]?.uris ?? [];
                if (code === 0 && uris.length > 0)
                    onAccepted?.(uris);
                else
                    onCancelled?.();
            });
        }, (errName, errMsg) => {
            console.warn("DBusService.pickFiles:", errName, errMsg);
            onCancelled?.();
        });
    }

    DBusProxy {
        id: portal
        service: "org.freedesktop.portal.Desktop"
        path: "/org/freedesktop/portal/desktop"
        iface: "org.freedesktop.portal.FileChooser"
    }

    Component {
        id: portalRequestComp
        DBusProxy {
            service: "org.freedesktop.portal.Desktop"
            iface: "org.freedesktop.portal.Request"
        }
    }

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
