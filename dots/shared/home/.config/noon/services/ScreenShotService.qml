pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils
import qs.common.functions

Singleton {
    id: root

    enum Regions {
        Full,
        Part,
        Window
    }

    readonly property string mainDir: Paths.services.screenshots
    readonly property string wshotBin: Paths.scripts.wshot
    readonly property string tempPrefix: "/tmp/noon_ss_"
    readonly property bool isBusy: mainProc.running
    readonly property bool hasRegion: regionW > 0 && regionH > 0

    property bool isSelecting: false
    property bool openSatty: false
    property real regionX: 0
    property real regionY: 0
    property real regionW: 0
    property real regionH: 0
    property var windowRects: []
    property string lastPath: ""
    property string lastError: ""

    signal screenshotCompleted(string path)
    signal screenshotCancelled
    signal screenshotFailed(string error)
    signal regionSelected(real x, real y, real w, real h, string label)

    function delete_temp(): void {
        NoonUtils.execDetached(["sh", "-c", `rm -f ${tempPrefix}*.png`]);
    }

    function startRegionSelect(): void {
        lastError = "";
        isSelecting = true;
    }

    function setRegion(x: real, y: real, w: real, h: real): void {
        regionX = x;
        regionY = y;
        regionW = w;
        regionH = h;
        isSelecting = false;
    }

    function clearRegion(): void {
        regionX = 0;
        regionY = 0;
        regionW = 0;
        regionH = 0;
    }

    function refreshWindowRects(): void {
        rectsProc.running = false;
        rectsProc.command = [root.wshotBin, "rects"];
        rectsProc.running = true;
    }

    function cancel(): void {
        if (!mainProc.running)
            return;
        mainProc.wasCancelled = true;
        mainProc.running = false;
        isSelecting = false;
        openSatty = false;
        screenshotCancelled();
    }

    function makePath(temp: bool): string {
        const stamp = new Date().toISOString().replace(/[:.]/g, "-");
        return temp ? `${root.tempPrefix}${stamp}.png` : `${root.mainDir}/screenshot-${stamp}.png`;
    }

    function formatGeom(x: real, y: real, w: real, h: real): string {
        const r = n => Math.round(n);
        return `${r(x)},${r(y)} ${r(w)}x${r(h)}`;
    }

    function buildArgs(target: string, path: string, opts): list<string> {
        const o = opts ?? {};
        const args = [root.wshotBin, "--json"];

        if (o.cursor)
            args.push("-c");
        if (o.freeze)
            args.push("-f");
        if (o.notify)
            args.push("-n");
        if (o.openParentDir)
            args.push("-o");
        if (o.scale > 0)
            args.push("-s", String(o.scale));
        if (o.output)
            args.push("--output-name", o.output);
        if (o.geom)
            args.push("-g", o.geom);

        args.push((o.copy ?? true) ? "copysave" : "save", target, path);
        return args;
    }

    function execute(out: string, args: list<string>): void {
        mainProc.running = false;
        mainProc.outPath = out;
        mainProc.completed = false;
        mainProc.wasCancelled = false;
        mainProc.stderrBuf = "";
        lastError = "";
        mainProc.command = args;
        mainProc.running = true;
    }

    function hideUI(): void {
        Globals.main.showScreenshot = false;
        Globals.main.beam.show = false;
        Globals.main.beam.reason = "default";
    }

    function takeFullScreenshot(path: string, opts): void {
        if (!path)
            return;
        execute(path, buildArgs(opts?.output ? "output" : "screen", path, opts));
    }

    function takeWindowScreenshot(path: string, opts): void {
        if (!path)
            return;
        isSelecting = true;
        execute(path, buildArgs("area", path, opts));
    }

    function takeRegionScreenshot(path: string, opts): void {
        if (!path)
            return;
        const geom = opts?.geom ?? (root.hasRegion ? formatGeom(regionX, regionY, regionW, regionH) : "");
        if (!geom) {
            isSelecting = true;
            execute(path, buildArgs("area", path, opts));
            return;
        }
        execute(path, buildArgs("area", path, Object.assign({}, opts, {
            geom
        })));
    }

    function request(obj): void {
        if (!obj)
            return;

        hideUI();
        const outPath = obj.path ?? makePath(obj.temp ?? false);
        openSatty = obj.annotate ?? false;

        const run = () => {
            if (obj.region === ScreenShotService.Regions.Full)
                takeFullScreenshot(outPath, obj);
            else if (obj.region === ScreenShotService.Regions.Window)
                takeWindowScreenshot(outPath, obj);
            else if (obj.region === ScreenShotService.Regions.Part)
                takeRegionScreenshot(outPath, obj);
            else {
                openSatty = false;
                lastError = `Unknown screenshot region: ${obj.region}`;
                screenshotFailed(lastError);
            }
        };

        const delay = obj.delay ?? 250;
        if (delay > 0)
            NoonUtils.inlineTimer(run, delay);
        else
            run();
    }

    Process {
        id: sattyProc
    }

    Process {
        id: rectsProc
        stdout: SplitParser {
            onRead: line => {
                if (!line.trim())
                    return;
                try {
                    const parsed = JSON.parse(line);
                    if (Array.isArray(parsed))
                        root.windowRects = parsed;
                } catch (e) {
                    console.warn("wshot rects parse error:", e, line);
                }
            }
        }
    }

    Process {
        id: mainProc
        property string outPath: ""
        property bool completed: false
        property bool wasCancelled: false
        property string stderrBuf: ""

        environment: ({
                "DEFAULT_TARGET_DIR": Paths.methods.trim(root.mainDir)
            })

        stdout: SplitParser {
            onRead: line => {
                if (!line.trim())
                    return;
                try {
                    const msg = JSON.parse(line);
                    if (msg.event === "rect") {
                        if (msg.w > 0 && msg.h > 0) {
                            root.setRegion(msg.x, msg.y, msg.w, msg.h);
                            root.regionSelected(msg.x, msg.y, msg.w, msg.h, msg.label ?? "");
                        } else {
                            root.isSelecting = false;
                        }
                    } else if (msg.event === "done") {
                        mainProc.completed = true;
                        if (msg.path)
                            mainProc.outPath = msg.path;
                    } else if (msg.event === "cancelled") {
                        mainProc.wasCancelled = true;
                    }
                } catch (e) {
                    console.warn("wshot stdout parse error:", e, line);
                }
            }
        }

        stderr: SplitParser {
            onRead: line => {
                const t = line.trim();
                if (t)
                    mainProc.stderrBuf = t;
            }
        }

        onExited: code => {
            const path = outPath;
            const ok = code === 0 && completed && !wasCancelled && path.length > 0;
            const cancelled = wasCancelled;
            const err = stderrBuf;
            const annotate = root.openSatty;

            outPath = "";
            completed = false;
            wasCancelled = false;
            stderrBuf = "";
            root.isSelecting = false;
            root.openSatty = false;

            if (ok) {
                root.lastPath = path;
                root.screenshotCompleted(path);
                if (annotate) {
                    sattyProc.running = false;
                    sattyProc.command = ["satty", "--filename", path];
                    sattyProc.running = true;
                }
            } else if (cancelled) {
                root.screenshotCancelled();
            } else {
                root.lastError = err || `wshot exited with code ${code}`;
                console.warn("ScreenShotService:", root.lastError);
                root.screenshotFailed(root.lastError);
            }
        }
    }
}
