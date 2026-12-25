import QtQuick
import qs.common
import qs.common.widgets

RedunduntMultiViewPanel {
    id: root
    path: Qt.resolvedUrl("./")

    tabButtonList: [
        {
            "icon": "window",
            "name": "Group",
            "component": "AppsGrid",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        },
        {
            "icon": "list",
            "name": "All",
            "component": "AppsList",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        }
    ]
}
