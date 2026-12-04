import QtQuick
import Quickshell

import qs.common
import qs.common.widgets
import qs.common.utils
import qs.services
import qs.data

import "modes"
import "overlays"

Variants {
    model: MonitorsInfo.focused

    StyledPanel {
        id: root
        name: "noanim_blurred_layer"
        required property var modelData
        readonly property string revealReason: Globals.main.beam.reason
        readonly property bool pinned: Globals.main.beam.pinned
        readonly property bool reveal: Globals.main.beam.show || pinned
        readonly property int elevationValue: Sizes.elevationMargin + (BarData.position === "bottom" ? BarData.currentInfo.appearance.size : 0)
        readonly property var contentMap: BeamData?.contentMap ?? ({})
        readonly property var currentModeData: contentMap[revealReason]
        readonly property bool ownsPopupRadius: currentModeData?.ignoreRadiusComplement ?? false
        readonly property real popupRadius: currentModeData?.popupRadius ?? Rounding.huge

        visible: true
        exclusiveZone: -1
        fill: true
        keyboardFocus: true
        focusHandler.active: root.reveal
        focusHandler.onCleared: root.hide()
        screen: modelData
        _layer: "Overlay"

        autoHide: true
        revealed: reveal
        hideDelay: bg.animationDuration + 50

        dismissArea.target: bg
        dismissArea.active: root.reveal && !root.pinned

        blur: BlurRegion {
            BlurRegion {
                target: popup
            }
            BlurRegion {
                target: bg
            }
        }

        mask: Region {
            Region {
                target: bg
                enabled: root.reveal
            }
            Region {
                target: hoverArea
            }
            Region {
                target: overlaysLoader
                enabled: overlaysLoader.active
            }
            Region {
                target: popup
                enabled: popup.opacity > 0
            }
            Region {
                width: dismissArea.visible ? root.width : 0
                height: dismissArea.visible ? root.height : 0
            }
        }

        function hide() {
            Globals.main.beam.show = false;
        }

        function open(reason) {
            Globals.main.beam.reason = reason;
            Globals.main.beam.show = true;
        }

        ScrimOverlay {
            shown: !!root.currentModeData?.dim && root.reveal
            onHide: root.hide()
        }

        StyledLoader {
            id: overlaysLoader
            readonly property var data: root.currentModeData ?? ({})
            anchors.fill: parent
            z: 0
            asynchronous: true
            active: root.reveal && (data.overlay?.length ?? 0) > 0
            source: Qt.resolvedUrl("./overlays/" + (data.overlay ?? "Stub") + ".qml")

            onLoaded: {
                if (ready && active && "hide" in _item)
                    _item?.hide?.connect(() => root.hide());
                if (!active)
                    root.focusHandler.clear();
            }
        }

        MouseArea {
            id: hoverArea
            z: -1
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            implicitHeight: Math.max(1, Sizes.hyprland.gapsOut - 2)
            hoverEnabled: true
            propagateComposedEvents: true
            acceptedButtons: Qt.NoButton
            scrollGestureEnabled: true

            Timer {
                repeat: true
                interval: 6000
                running: root.reveal && (root.revealReason === "default" ? BeamData.query.length === 0 : (root.currentModeData?.timeout ?? true))
                onTriggered: root.hide()
            }

            onWheel: wheel => {
                wheel.accepted = true;
                if (wheel.modifiers === Qt.ControlModifier) {
                    if (wheel.angleDelta.y !== 0)
                        root.open(wheel.angleDelta.y < 0 ? "appearance" : "default");
                    return;
                }
                bg.dragBy(-wheel.angleDelta.y / 400);
            }

            DropArea {
                anchors.fill: parent
                keys: ["text/uri-list"]
                onDropped: drop => {
                    if (!drop?.hasUrls || drop.urls.length === 0)
                        return;
                    const urls = drop.urls.map(url => url.toString());
                    if (urls[0].startsWith("file://"))
                        Mem.states.sidebar.shelf.filePaths = [...Mem.states.sidebar.shelf.filePaths, ...urls];
                    else
                        NoonUtils.runDownloader(urls[0]);
                }
            }
        }

        BeamPopup {
            id: popup
            target: bg
            reveal: root.reveal && root.revealReason === "default"
            topRadius: root.ownsPopupRadius ? root.popupRadius : target.bottomRadius
            bottomRadius: root.ownsPopupRadius ? root.popupRadius : (shown ? Rounding.tiny : target.bottomRadius)
        }

        StyledRectangularShadow {
            target: popup
            transparency: 0.8
            show: popup?.shown ?? false
        }

        BeamBg {
            id: bg
            z: 999
            reveal: root.reveal
            elevationValue: root.elevationValue
            color: root.currentModeData?.transparent ? "transparent" : Colors.colBackground
            contentSource: Qt.resolvedUrl("modes/" + (root.currentModeData?.component ?? "ContentViewItem") + ".qml")
            topRadius: popup?.shown ? popup.bottomRadius : bg.bottomRadius
            bottomRadius: root.currentModeData?.radius ?? Rounding.silly
            animationDuration: Mem.options.beam.appearance.animationDuration ?? 300

            onContentLoaded: item => {
                if (root.reveal && "focusItem" in item)
                    item.focusItem.forceActiveFocus();

                const targetStr = root.currentModeData?.target;

                item.bg = bg;
                item.popup = popup;

                if (!(root.currentModeData?.when ?? false) || !targetStr)
                    return;

                const parts = targetStr.split('.');
                const property = parts.pop();
                eval(parts.join('.'))[property] = Qt.binding(() => root.currentModeData?.when ?? false);
            }
        }
    }
}
