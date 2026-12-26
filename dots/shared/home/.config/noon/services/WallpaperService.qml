pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.common
import qs.common.utils
import qs.common.functions

Singleton {
    id: root

    property bool fgReady: false
    property string lastPositionedFg: ""
    readonly property var looks: Mem.options.looks
    readonly property var currentCombination: looks.combinations?.find(i => i.name === looks.combination) ?? {}
    readonly property string paletteKey: [looks?.mode, looks?.scheme, looks?.combination, looks?.extractedColor].join("|")
    onPaletteKeyChanged: NoonUtils.inlineTimer(() => root.changeAccentColor(looks.extractedColor), 50)
    readonly property bool depthMode: Mem.options.desktop.bg.depthMode
    readonly property bool autoProcessFg: Mem.options.desktop.bg.autoProcessFg
    readonly property string currentWallpaper: looks.currentBg ?? Qt.resolvedUrl(Paths.wallpapers.defaultBg)
    readonly property string currentFgPath: getFgPathOf(currentWallpaper)
    readonly property string currentFolderPath: looks.currentFolder
    readonly property string palette: Mem.options.appearance.colors.palettePath
    property bool wallpaperFolderSlash: false
    property int wallpaperRevision: 0
    readonly property string wallpaperFolder: {
        const base = String(root.currentFolderPath).replace(/\/+$/, "");
        return base + (root.wallpaperFolderSlash ? "/" : "");
    }
    readonly property var availableShaders: {
        const shaders = [];
        for (let i = 0; i < shaderModel.count; i++) {
            const name = String(shaderModel.get(i, "fileName")).replace(/\.frag\.qsb$/, "");
            if (name.length > 0)
                shaders.push(name);
        }
        return shaders;
    }
    readonly property Process thumbnailGenerator: Process {}
    readonly property FolderListModel shaderModel: FolderListModel {
        folder: Qt.resolvedUrl(Paths.wallpapers.shaders)
        nameFilters: ["*.frag.qsb"]
        showDirs: false
        showFiles: true
        sortField: FolderListModel.Name
    }
    readonly property FolderListModel wallpaperModel: FolderListModel {
        folder: root.wallpaperFolder
        nameFilters: [...NameFilters.picture, ...NameFilters.video]
        showDirs: false
        showFiles: true
        sortField: FolderListModel[TextUtils.capitalizeFirstLetter(Mem.options.services.wallpapers.order)]
        onCountChanged: root.generateThumbnails(root.currentFolderPath)
        onSortFieldChanged: root.wallpaperFolderSlash = !root.wallpaperFolderSlash
        onStatusChanged: {
            if (status === FolderListModel.Ready)
                root.wallpaperRevision++;
        }
    }
    onCurrentWallpaperChanged: Qt.callLater(syncFg)

    onPaletteChanged: refreshPalette()
    Timer {
        interval: 500
        repeat: true
        running: root.depthMode && root.autoProcessFg && !root.fgReady
        onTriggered: {
            root.fgReady = Paths.methods.exists(root.currentFgPath);
            if (root.fgReady)
                root.autoPosClock();
        }
    }
    function refreshPalette() {
        if (!Mem.ready || !palette || palette === "auto")
            return;
        root.loadJson(palette);
    }
    function syncFg() {
        if (!Mem.ready)
            return;
        root.fgReady = root.depthMode && Paths.methods.exists(root.currentFgPath);
        if (root.fgReady)
            autoPosClock();
        else if (root.depthMode && root.autoProcessFg)
            GowallService.removeBackground(root.currentWallpaper);
    }

    function autoPosClock() {
        if (!root.fgReady || !root.depthMode)
            return;
        if (root.currentFgPath === root.lastPositionedFg)
            return;
        root.lastPositionedFg = root.currentFgPath;
        const clock = Mem.states.desktop.clock;
        const aspect = Math.min(5, Math.max(0.2, Globals.clockAspect || (clock.horizontal ? 1.9 : 0.48)));
        posProc.running = false;
        posProc.command = [Paths.scripts.positionClock, clean(currentFgPath), String(aspect)];
        posProc.running = true;
    }

    function getFgPathOf(fileUrl) {
        return clean(Paths.wallpapers.depthDir + Qt.md5(clean(fileUrl)) + ".png");
    }

    function clean(fileUrl) {
        return Paths.methods.trim(fileUrl);
    }

    function shaderPathFor(name) {
        return name ? Paths.wallpapers.shaders + "/" + name + ".frag.qsb" : "";
    }

    function generateThumbnails(directory) {
        if (thumbnailGenerator.running)
            return;
        const cmd = [Paths.scripts.thumbnails, "-d", clean(directory)];
        thumbnailGenerator.command = cmd;
        thumbnailGenerator.running = true;
    }

    function getThumbnailPath(fileUrl) {
        if (!fileUrl)
            return "";
        const raw = String(fileUrl);
        const uri = raw.startsWith("file://") ? raw : "file://" + raw;
        const cacheDir = clean(Paths.standard.cache);
        return cacheDir + "/media/thumbnails/wallpapers/" + Qt.md5(uri) + ".png";
    }

    function updateScheme(selectedMode) {
        if (palette === "auto")
            looks.scheme = selectedMode.startsWith("scheme-") ? selectedMode : `scheme-${selectedMode}`;
    }

    function setShellMode(mode) {
        looks.mode = mode;
    }

    function toggleShellMode() {
        root.setShellMode(looks.mode === "dark" ? "light" : "dark");
    }

    function _cmd(...args) {
        if (mainProc.running)
            mainProc.running = false;
        mainProc.command = [Paths.scripts.colors, ...args];
        mainProc.running = true;
    }

    function loadJson(file) {
        _cmd("json", `${clean(file)}`, "--mode", `${looks.mode}`);
    }

    function pickAccentColor() {
        if (palette === "auto")
            _cmd("pick");
    }

    function changeAccentColor(color) {
        if (!color || palette !== "auto")
            return;
        looks.extractedColor = `${color}`;
        const combo = root.currentCombination;
        _cmd("color", `${color}`, "--mode", `${looks.mode}`, "--scheme", `${looks.scheme}`, `--contrast=${combo.contrast ?? 0}`, `--darkness=${combo.darkness ?? 0}`, `--lightness=${combo.lightness ?? 0}`);
    }

    function changeAccentFromImage(file) {
        _cmd("analyze", `${clean(file)}`);
    }

    function applyWallpaper(fileUrl) {
        looks.currentBg = `${fileUrl}`;
        if (root.palette === "auto")
            changeAccentFromImage(fileUrl);
        Paths.methods.createLink(looks.currentBg, Paths.standard.home + "/.wall.png");
    }

    function applyRandomWallpaper() {
        if (wallpaperModel.count > 0)
            applyWallpaper(wallpaperModel.get(Math.floor(Math.random() * wallpaperModel.count), "fileUrl"));
    }

    Fetcher {
        id: mainProc
        autoRun: false
        mute: true
        onDataChanged: if (this.data?.color) {
            if (looks.autoShellMode && data.suggestedMode)
                looks.mode = data.suggestedMode;
            if (looks.autoSchemeSelection && data.suggestedScheme)
                looks.scheme = data.suggestedScheme;
            if (data.isBright !== undefined)
                looks.isBright = data.isBright;
            if (data.isLive !== undefined)
                looks.isLive = data.isLive;
            looks.extractedColor = data.color;
        }
    }

    Fetcher {
        id: posProc
        onDataChanged: if (this.data) {
            const binds = ["fitX", "fitY", "fitW", "fitH"];
            binds.forEach(i => {
                Mem.states.desktop.clock[i] = posProc.data[i];
            });
        }
    }
}
