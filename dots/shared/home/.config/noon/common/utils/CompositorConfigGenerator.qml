import QtQuick
import Quickshell.Io

/*
Abstract file-sync helper for generated compositor configs.
Provide `filePath` and `text`; changes to `text` are written atomically when different from disk.
*/

QtObject {
    id: root

    required property string filePath
    required property string text
    property string tag: "CompositorConfigGenerator"
    property string lastWritten: ""
    property bool ready: false

    function write() {
        if (!root.ready || !mirrorFile || !mirrorFile.path || root.lastWritten === root.text)
            return;
        root.lastWritten = root.text;
        mirrorFile.setText(root.text);
    }

    Component.onCompleted: {
        root.ready = true;
        if (mirrorFile.path)
            mirrorFile.reload();
    }

    onTextChanged: root.write()
    onFilePathChanged: {
        root.lastWritten = "";
        if (root.ready && mirrorFile.path)
            mirrorFile.reload();
    }

    readonly property FileView mirrorFile: FileView {
        path: root.filePath
        watchChanges: false
        printErrors: true

        onLoaded: {
            root.lastWritten = mirrorFile.text();
            root.write();
        }

        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.write();
        }

        onSaveFailed: error => {
            root.lastWritten = "";
            console.warn(root.tag + ": failed to write", root.filePath, error);
        }
    }
}
