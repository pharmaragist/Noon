pragma Singleton
import QtQuick
import qs.common
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var entries: []
    readonly property string cacheDir: Paths.services.clipboardCache

    function refresh() {
        dbView.reload();
        if (!listProcess.running)
            listProcess.running = true;
    }

    function latestImageUri() {
        const top = root.entries[0];
        if (!top || !top.isImage || !top.imagePath)
            return "";
        NoonUtils.execDetached(`mkdir -p '${root.cacheDir}' && test -f '${top.imagePath}' || cliphist decode '${top.id}' > '${top.imagePath}'`);
        return "file://" + top.imagePath;
    }

    function copyById(id) {
        if (!id)
            return;
        Quickshell.execDetached(["sh", "-c", `cliphist decode '${String(id).replace(/'/g, "'\\''")}' | wl-copy`]);
    }

    function copyByIndex(index) {
        if (index < 0 || index >= entries.length)
            return;
        copyById(entries[index].id);
    }

    function copy(entry) {
        if (!entry)
            return;
        if (typeof entry === "object" && entry.id !== undefined)
            copyById(entry.id);
        else
            Quickshell.execDetached(["wl-copy", "--", String(entry)]);
    }

    function deleteEntry(index) {
        if (index < 0 || index >= entries.length)
            return;
        Quickshell.execDetached(["cliphist", "delete", String(entries[index].id)]);
    }

    function wipe() {
        Quickshell.execDetached(["cliphist", "wipe"]);
    }

    function isImage(index) {
        const entry = entries[index];
        return entry ? (entry.isImage ?? false) : false;
    }

    function getImagePath(entry) {
        return (entry && entry.isImage && entry.imagePath) ? entry.imagePath : "";
    }

    function ensureImageCache() {
        const ids = root.entries.filter(e => e.isImage).map(e => e.id);
        if (ids.length === 0)
            return;

        const cmds = ids.map(id => `test -f '${root.cacheDir}/${id}.png' || cliphist decode '${id}' > '${root.cacheDir}/${id}.png'`);
        Quickshell.execDetached(["sh", "-c", `mkdir -p '${root.cacheDir}' && ${cmds.join(" && ")}`]);
    }

    Process {
        id: listProcess
        command: ["cliphist", "list"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = listProcess.stdout.text.trim();
                const list = [];
                if (raw.length > 0) {
                    const lines = raw.split('\n');
                    for (let i = 0; i < lines.length; i++) {
                        const line = lines[i];
                        const tabIdx = line.indexOf('\t');
                        const id = tabIdx >= 0 ? line.substring(0, tabIdx).trim() : line.trim();
                        const text = tabIdx >= 0 ? line.substring(tabIdx + 1) : "";
                        const img = text.startsWith("[[");
                        list.push({
                            id: id,
                            index: i,
                            text: text,
                            isImage: img,
                            imagePath: img ? `${root.cacheDir}/${id}.png` : ""
                        });
                    }
                }
                root.entries = list;
                root.ensureImageCache();
            }
        }
    }

    FileView {
        id: dbView
        path: Paths.standard.home + "/.cache/cliphist/db"
        watchChanges: true
        onFileChanged: root.refresh()
        Component.onCompleted: root.refresh()
    }
}
