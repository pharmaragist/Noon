import QtQuick
import Quickshell.Io
import qs.common
import qs.common.utils
import qs.common.widgets

QtObject {
    id: root

    required property string source
    required property string target
    property int writeDelay: 100
    property bool enabled: true

    readonly property bool ready: enabled && Mem.ready && source !== "" && target !== ""

    property var _buf: []
    property var _getters: []
    property string lastWritten: ""
    property bool targetReady: false

    readonly property string renderedText: {
        if (!root.ready)
            return "";
        const buf = root._buf;
        const g = root._getters;
        if (!buf.length)
            return "";
        try {
            for (let i = 0; i < g.length; ++i)
                buf[i * 2 + 1] = g[i]();
            return buf.join("");
        } catch (e) {
            console.warn("TemplateFileSync: eval error:", e);
            return "";
        }
    }

    function compile(tpl) {
        if (!tpl) {
            root._buf = [];
            root._getters = [];
            return;
        }

        const buf = [];
        const getters = [];
        let last = 0;
        let i = 0;

        while (i < tpl.length) {
            const start = tpl.indexOf("${", i);
            if (start === -1)
                break;

            let depth = 1;
            let j = start + 2;
            while (j < tpl.length && depth > 0) {
                if (tpl[j] === "{") depth++;
                else if (tpl[j] === "}") depth--;
                j++;
            }

            if (depth !== 0) {
                console.warn("TemplateFileSync: unclosed '${' at index", start);
                break;
            }

            const expr = tpl.slice(start + 2, j - 1);
            try {
                const fn = eval("() => (" + expr + ")");
                buf.push(tpl.slice(last, start), "");
                getters.push(fn);
            } catch (e) {
                console.warn("TemplateFileSync: compile error in '${" + expr + "}':", e);
                buf.push(tpl.slice(last, j), "");
                getters.push(() => "");
            }

            last = j;
            i = j;
        }

        buf.push(tpl.slice(last));
        root._buf = buf;
        root._getters = getters;
    }

    function scheduleWrite() {
        if (!root.ready || !root._buf.length || !root.targetReady || !targetFile.path)
            return;
        _writeTimer.restart();
    }

    function flushWrite() {
        _writeTimer.stop();
        if (!root.ready || !root._buf.length || !root.targetReady || !targetFile.path)
            return;
        const out = root.renderedText;
        if (root.lastWritten === out)
            return;
        root.lastWritten = out;
        targetFile.setText(out);
    }

    readonly property Timer _writeTimer: Timer {
        interval: root.writeDelay
        repeat: false
        onTriggered: root.flushWrite()
    }

    Component.onDestruction: {
        if (_writeTimer.running)
            root.flushWrite();
    }

    onReadyChanged: if (!ready) _writeTimer.stop()
    onSourceChanged: if (sourceFile.path) sourceFile.reload()
    onTargetChanged: {
        _writeTimer.stop();
        root.targetReady = false;
        if (targetFile.path)
            targetFile.reload();
    }
    onRenderedTextChanged: root.scheduleWrite()

    readonly property FileView sourceFile: FileView {
        path: root.source
        watchChanges: true
        printErrors: true

        onFileChanged: reload()
        onLoaded: {
            root.compile(sourceFile.text());
            if (root.ready && root.lastWritten !== root.renderedText)
                root.scheduleWrite();
        }
    }

    readonly property FileView targetFile: FileView {
        path: root.target
        watchChanges: false
        printErrors: true

        onLoaded: {
            root.lastWritten = targetFile.text();
            root.targetReady = true;
            if (root.ready && root.lastWritten !== root.renderedText)
                root.scheduleWrite();
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.lastWritten = "";
                root.targetReady = true;
                root.scheduleWrite();
            }
        }
    }
}
