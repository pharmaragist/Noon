import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common
import qs.common.utils

PanelWindow {
    id: root
    property string name: ""
    property string shell: "noon"
    property string layerName: "standard"
    property int _margins: 0
    property bool fill: false
    property bool keyboardFocus: dismissAreaItem.active
    property string _layer: "Top"
    property Region blur: null

    property bool autoHide: !Compositor?.isHyprland ?? false
    property bool revealed: true
    property int hideDelay: 350
    property bool _shown: true

    visible: autoHide ? _shown : true
    focusable: keyboardFocus

    color: "transparent"
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Auto
    WlrLayershell.layer: WlrLayer[_layer]
    WlrLayershell.namespace: shell + ":" + layerName
    WlrLayershell.keyboardFocus: root.keyboardFocus ? WlrKeyboardFocus.None : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: root.blur

    margins {
        top: _margins
        bottom: _margins
        left: _margins
        right: _margins
    }

    anchors {
        top: fill
        bottom: fill
        left: fill
        right: fill
    }

    onRevealedChanged: {
        if (!autoHide)
            return;
        if (revealed) {
            hideTimer.stop();
            _shown = true;
        } else {
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: root.hideDelay
        onTriggered: {
            if (!root.revealed)
                root._shown = false;
        }
    }

    property FocusHandler focusHandler: FocusHandler {
        windows: [root]
    }

    DismissArea {
        id: dismissAreaItem
        panel: root
        onDismiss: focusHandler.cleared()
    }
    property alias dismissArea: dismissAreaItem
}
