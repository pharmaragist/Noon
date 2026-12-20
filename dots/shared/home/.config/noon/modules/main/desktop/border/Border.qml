import QtQuick
import Quickshell
import qs.data
import qs.common

Variants {
    id: borders
    model: MonitorsInfo.all

    BorderPanel {
        id: panel
        required property var modelData
        screen: modelData

        Binding {
            target: Exclusions
            property: "borders"
            value: panel
            when: !!panel && !!Exclusions
        }
    }
}
