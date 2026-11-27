pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property var availableIconThemes: Mem.store.services.icons.availableIconThemes ?? []
    readonly property var availableIconThemeIds: availableIconThemes.map(theme => theme.id)
    readonly property var availableCursors: Mem.store.services.icons.availableCursorThemes
    readonly property list<string> baseCmd: [Paths.scripts.dePortal]
    readonly property string currentIconTheme: Mem.options.desktop.icons.currentIconTheme

    onCurrentIconThemeChanged: setIconTheme(currentIconTheme)
    Component.onCompleted: reload()

    function setIconTheme(id) {
        if (id && Mem.ready && currentIconTheme !== id) {
            NoonUtils.execDetached([...baseCmd, "icons", id]);
            Mem.options.desktop.icons.currentIconTheme = id
        }
    }

    function setCursor(name, size) {
        if (!name || !Mem.ready)
            return;
        const value = String(size || Mem.hypr.cursor_size || 24);
        Mem.env.XCURSOR_THEME = name;
        NoonUtils.execDetached([...baseCmd, "cursor", name, value]);
        NoonUtils.execDetached(["hyprctl", "setcursor", name, value]);
    }

    function reload() {
        if (!fetcher.running)
            fetcher.running = true;
        if (!cursorFetcher.running)
            cursorFetcher.running = true;
    }

    Connections {
        target: Mem.hypr
        ignoreUnknownSignals: true

        function onCursor_themeChanged() {
            root.setCursor(Mem.hypr.cursor_theme, Mem.hypr.cursor_size);
        }

        function onCursor_sizeChanged() {
            root.setCursor(Mem.hypr.cursor_theme, Mem.hypr.cursor_size);
        }
    }

    Fetcher {
        id: fetcher
        running: availableIconThemes.length === 0
        onDataChanged: {
            const payload = typeof data === "string" ? JSON.parse(data) : data;
            Mem.store.services.icons.availableIconThemes = payload?.icons ?? [];
        }
        command: [...baseCmd, "list", "icons", "-v", "-j"]
    }

    Fetcher {
        id: cursorFetcher
        running: root.availableCursors.length === 0
        onDataChanged: {
            const payload = typeof data === "string" ? JSON.parse(data) : data;
            Mem.store.services.icons.availableCursorThemes = payload?.cursor ?? [];
        }
        command: [...baseCmd, "list", "cursor", "-j"]
    }
}
