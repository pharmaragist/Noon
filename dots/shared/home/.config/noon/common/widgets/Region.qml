import QtQuick
import Quickshell

Region {
    id: root

    property bool enabled: true
    property Item target: null
    property Item relativeTo: target?.Window.window?.contentItem ?? null

    readonly property TransformWatcher _watcher: TransformWatcher {
        a: root.enabled && root.target && root.relativeTo ? root.relativeTo : null
        b: root.enabled && root.target && root.relativeTo ? root.target : null
    }

    readonly property point _origin: {
        _watcher.transform;
        return target && relativeTo ? target.mapToItem(relativeTo, 0, 0) : Qt.point(-1, -1);
    }

    x: _origin.x
    y: _origin.y
    width: target && enabled ? target.width : -1
    height: target && enabled ? target.height : -1
    radius: target?.radius ?? -1
    topLeftRadius: target?.topLeftRadius ?? -1
    topRightRadius: target?.topRightRadius ?? -1
    bottomLeftRadius: target?.bottomLeftRadius ?? -1
    bottomRightRadius: target?.bottomRightRadius ?? -1
}
