import QtQuick
import qs.common
import qs.common.widgets

RedunduntMultiViewPanel {
    id: root
    path: Qt.resolvedUrl("./")
    onAccepted: item?.dispatchCurrent?.()
    tabButtonList: [
        {
            "icon": "content_paste",
            "name": "History",
            "component": "pages/HistoryPage",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        },
        {
            "icon": "sentiment_calm",
            "name": "Emojis",
            "component": "Emojis",
            "preloadTable": {
                "debouncedQuery": null,
                "expanded": null
            }
        }
    ]
}
