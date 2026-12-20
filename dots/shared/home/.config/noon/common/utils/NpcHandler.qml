import QtQuick
import Quickshell.Io
import qs.common

IpcHandler {
    Component.onCompleted: {
        Ipc.register(target, this);
        console.log("[Noon] ipc route registered: " + target);
    }
    Component.onDestruction: Ipc.unregister(target, this)
}
