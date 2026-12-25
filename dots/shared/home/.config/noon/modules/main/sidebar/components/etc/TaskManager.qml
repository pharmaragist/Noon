import QtQuick
import qs.common
import qs.common.widgets
import "pages"

RedunduntMultiViewPanel {
    id: root
    path: Qt.resolvedUrl("./")

    tabButtonList: [
        {
            "icon": "list",
            "name": "Processes",
            "component": "pages/ProcessesPage",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        },
        {
            "icon": "leaderboard",
            "name": "Resources",
            "component": "pages/ResourcesPage",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        }
    ]
}
