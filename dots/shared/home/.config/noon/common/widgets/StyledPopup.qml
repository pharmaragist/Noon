import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.common
import qs.data

BlobPanel {
    id: root

    property Item hoverTarget: null
    property bool extraVisibilityCondition: true
    property bool alternateVisibilityCondition: false
    property int contentMargins: 40
    property bool popupBackgroundBorders: true
    property color popupBackgroundColor: Colors.colLayer0
    property real popupBackgroundMargin: Padding.verylarge

    morphGroup: "popup"
    side: BarData.position
    fill: false
    closeDelay: 150
    targetScreen: hoverTarget?.QsWindow?.window?.screen ?? null
    length: (horiz ? (content?.implicitWidth ?? 0) : (content?.implicitHeight ?? 0)) + contentMargins
    depth: (horiz ? (content?.implicitHeight ?? 0) : (content?.implicitWidth ?? 0)) + contentMargins
    active: !!hoverTarget && ((((hoverTarget?.containsMouse ?? false) || hovered) && extraVisibilityCondition) || alternateVisibilityCondition)
    lazy: true
    pos: {
        void active;
        const win = hoverTarget?.QsWindow?.window;
        if (!hoverTarget || !panel || !win)
            return 0;
        const c = win.mapFromItem(hoverTarget, hoverTarget.width / 2, hoverTarget.height / 2);
        if (!c)
            return 0;
        const span = horiz ? panel.width : panel.height;
        const offset = horiz ? (Exclusions.table?.left ?? 0) : (Exclusions.table?.top ?? 0);
        const r = Math.max(0, Math.min(span - length, (horiz ? c.x : c.y) + offset - length / 2));
        return Number.isFinite(r) ? r : 0;
    }
}
