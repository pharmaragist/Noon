pragma Singleton
pragma ComponentBehavior: Bound
import Quickshell
import qs.common
import qs.common.functions

Singleton {
    id: root

    function init(force = false) {
        if (!force && !Mem.states.desktop.firstRun)
            return;
        doFlags();
        doXDPH();
        doPaths();
        doEntries();
        WallpaperService.applyWallpaper(Paths.wallpapers.defaultBg);
        console.warn("All Done !");
    }

    function doPaths() {
        const p = Paths;

        const batchCreate = group => {
            const gp = ObjectUtils.toPlainObject(p[group]);
            for (const path of Object.values(gp)) {
                if (p.methods.isFile(path))
                    return;
                p.methods.mkdir(path);
            }
        };
        const all = ["standard", "services", "wallpapers", "plugins"];
        all.forEach(gp => batchCreate(gp));

        p.methods.mkdir([p.venv, p.shellConfigs]);
        console.warn("Paths Are Set");
    }

    function doFlags() {
        Mem.states.desktop.firstRun = false;
        Mem.options.desktop.shell.mode = "main";
        console.warn("Flags Are Set");
    }

    function doXDPH() {
        const config = Paths.methods.trim(Paths.standard.config);

        Paths.methods.createFileWith(config + "/hypr/xdph.conf", `
 screencopy { custom_picker_binary = ${Paths.scripts.screenShareWatcher} }
        `);
        console.warn("Screen Sharing Hack is Set");
    }

    function doEntries() {
        const link = (source, target) => NoonUtils.execDetached([Paths.scripts.linkEntries2Bin, source, "-o", target]);
        const binaries = () => link(Paths.assets + "/entries", "-o", "~/.local/bin");
        const desktop = () => link(Paths.assets + "/desktop", "-o", "~/.local/share/applications");
        desktop()
        binaries()
    }
}
