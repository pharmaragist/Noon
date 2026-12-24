import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.common
import qs.services

Scope {
    id: root

    signal accepted

    property string query: ""
    property int currentIndex: 0
    property int resultCount: 0
    function setCurrentIndex(index) {
        if (index == currentIndex)
            return;
        currentIndex = index;
    }

    function selectCategory(category) {
        for (let i = 0; i < root.categories.length; i++) {
            const thisCategoryName = root.categories[i].name;
            if (thisCategoryName.startsWith(category) || category.startsWith(thisCategoryName)) {
                null;
                return;
            }
        }
    }
    property list<var> categories: [
        {
            name: qsTr("All"),
            prefix: ""
        },
        {
            name: qsTr("Apps"),
            prefix: ""
        },
        {
            name: qsTr("Actions"),
            prefix: "/"
        },
        {
            name: qsTr("Clipboard"),
            prefix: ":c"
        },
        {
            name: qsTr("Emojis"),
            prefix: ":e"
        },
        {
            name: qsTr("Math"),
            prefix: "="
        },
        {
            name: qsTr("Commands"),
            prefix: ">"
        },
        {
            name: qsTr("Web"),
            prefix: "?"
        },
    ]

}
