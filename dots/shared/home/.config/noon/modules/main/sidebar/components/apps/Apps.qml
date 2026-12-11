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
                "searchQuery": root.searchQuery,
                "expanded": root.expanded
            }
        },
        {
            "icon": "list",
            "name": "All",
            "component": "AppsList",
            "preloadTable": {
                "searchQuery": root.searchQuery,
                "expanded": root.expanded
            }
        }
    ]
}
