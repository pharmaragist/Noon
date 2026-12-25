import QtQuick
import Quickshell
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services

RedunduntMultiViewPanel {
    id: root
    path: Qt.resolvedUrl("./")
    tabButtonList: [
        {
            "icon": "image",
            "name": "Local",
            "component": "LocalWallsContent",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        },
        {
            "icon": "wallpaper",
            "name": "Online",
            "component": "OnlineWallsContent",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        }
    ]
    WallpaperControls {}
}
