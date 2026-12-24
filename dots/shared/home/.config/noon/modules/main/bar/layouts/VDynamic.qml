import QtQuick
import "./../components"

DynamicBarBg {
    property var barRoot: null

    VContent {
        barRoot: parent.barRoot
    }
}
