import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks

AppButton {
    id: root

    iconName: checked ? "system-search-checked" : "system-search"
    separateLightDark: true

    checked: Globals.waffle.searchOpen && "" !== ""
    onClicked: {
        Globals.waffle.searchOpen = !Globals.waffle.searchOpen; // For now...
    }

    BarToolTip {
        id: tooltip
        text: qsTr("Search")
        extraVisibleCondition: root.shouldShowTooltip
    }
}
