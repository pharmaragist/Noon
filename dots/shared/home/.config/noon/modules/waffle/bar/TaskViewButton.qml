import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks

AppButton {
    id: root

    iconName: (down && !checked) ? "task-view-pressed" : "task-view"
    pressedScale: checked ? 5/6 : 1
    separateLightDark: true

    checked: Globals.waffle.overviewOpen
    onClicked: {
        Globals.waffle.overviewOpen = !Globals.waffle.overviewOpen;
    }

    BarToolTip {
        extraVisibleCondition: root.shouldShowTooltip
        text: qsTr("Task View") // Should be a preview of workspaces, but we'll have this for now...
    }
}
