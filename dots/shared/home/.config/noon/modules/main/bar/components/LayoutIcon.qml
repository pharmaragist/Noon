import QtQuick
import Quickshell
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

MaterialShapeWrappedSymbol {
    id: root

    visible: values.length > 0

    readonly property string mode: Mem.wm.layout ?? ""
    readonly property var values: Compositor.currentInfo?.layouts ?? []

    function cycleLayout() {
        if (values.length === 0) return;
        const idx = values.indexOf(mode);
        const nextLayout = values[(idx + 1) % values.length];
        Mem.wm.layout = nextLayout;
        Compositor.setLayout?.(nextLayout);
    }

    function matchConfig(map, fallback) {
        for (const [k, v] of Object.entries(map)) {
            if (mode.includes(k)) return v;
        }
        return fallback;
    }

    fill: 1
    implicitSize: 32

    text: matchConfig({
        "scroll": "view_array",
        "grid": "grid_view",
        "mono": "web_asset",
        "dwindle": "view_comfy",
        "master": "auto_awesome_mosaic"
    }, "grid_view")

    _shape: matchConfig({
        "scroll": "Pill",
        "grid": "Cookie4Sided",
        "mono": "Circle",
        "dwindle": "Clover8Leaf",
        "master": "Cookie6Sided"
    }, "Circle")

    color: matchConfig({
        "scroll": Colors.colPrimary,
        "grid": Colors.colSecondary,
        "mono": Colors.colTertiary ?? Colors.colLayer3,
        "dwindle": Colors.colLayer3,
        "master": Colors.colSecondaryContainer ?? Colors.colLayer3
    }, Colors.colLayer3)

    colSymbol: matchConfig({
        "scroll": Colors.colOnPrimary,
        "grid": Colors.colOnSecondary,
        "mono": Colors.colOnTertiary ?? Colors.colOnLayer3,
        "dwindle": Colors.colOnLayer3,
        "master": Colors.colOnSecondaryContainer ?? Colors.colOnLayer3
    }, Colors.colOnLayer3)

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.cycleLayout()
    }
}
