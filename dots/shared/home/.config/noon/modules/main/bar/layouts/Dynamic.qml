import QtQuick
import "./../components"

DynamicBarBg {
    property var barRoot: null

    Content {
        barRoot: parent.barRoot
    }
}
