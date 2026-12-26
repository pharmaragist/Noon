import QtQuick
import qs.services
import qs.common
import qs.common.widgets
import "pages"

RedunduntMultiViewPanel {
    id: root

    readonly property string currentPagePath: "pages/" + (Mem.beats.options.homePageStyle ?? "Seamless")

    path: Qt.resolvedUrl("./")
    colors: MediaPlayerService?.colors
    clip: true
    radius: Rounding.normal
    padding: Padding.large

    tabButtonList: [
        {
            "icon": "music_note",
            "name": "Now",
            "component": root.currentPagePath
        },
        {
            "icon": "list",
            "name": "Tracks",
            "component": "pages/LocalTracksPage"
        },
        {
            "icon": "graphic_eq",
            "name": "Eq",
            "component": "pages/Eq"
        },
        {
            "icon": "tune",
            "name": "Mixer",
            "component": "pages/Mixer"
        },
    ]
}
