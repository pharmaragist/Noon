import QtQuick
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.data
import qs.services
import "modes"

Variants {
    model: MonitorsInfo.focused

    MobileBlobPanel {
        id: root

        required property var modelData
        readonly property var beam: Globals.main.beam
        readonly property var contentMap: BeamData?.contentMap ?? ({})
        readonly property bool reveal: beam.show || beam.pinned || editMode
        readonly property bool canDismiss: beam.payload?.canDismiss ?? true
        readonly property var mode: contentMap[revealReason]
        readonly property url contentSource: Qt.resolvedUrl("modes/" + (mode?.component ?? "ContentViewItem") + ".qml")

        property string revealReason: "default"
        property url _lastContent: ""
        alignment: Qt.AlignHCenter
        active: reveal
        targetScreen: modelData
        dismissOnOutside: beam.show && !beam.pinned && canDismiss
        focusable: beam.show
        focusItem: stack.currentItem?.focusItem ?? content
        depth: Math.max(0, stack.implicitWidth)
        length: Math.max(0, stack.implicitHeight)
        style: Mem.options.beam.appearance?.style ?? "bulge"
        dimAround: mode?.dim ? 0.5 : 0
        persistKey: "beam"

        function loadContent() {
            if (!reveal || !contentSource.toString() || contentSource === _lastContent)
                return;
            _lastContent = contentSource;
            stack.currentItem ? stack.replace(contentSource) : stack.push(contentSource);
        }

        function applyContent(item) {
            if (!item)
                return;
            if (!(mode?.when ?? false) || !mode?.target)
                return;
            const parts = mode.target.split(".");
            const prop = parts.pop();
            eval(parts.join("."))[prop] = Qt.binding(() => mode?.when ?? false);
        }

        function hide() {
            if (canDismiss)
                beam.show = false;
        }

        function openMode(reason) {
            const target = reason || "default";
            if (!(contentMap[target]?.enabled ?? true))
                return;
            beam.reason = target;
            beam.show = true;
        }

        onRevealChanged: {
            if (!reveal)
                return;
            revealReason = beam.reason || "default";
            loadContent();
        }
        onContentSourceChanged: loadContent()
        onDismissed: hide()
        onOpened: applyContent(stack.currentItem)

        FocusScope {
            id: content

            Timer {
                id: autoHideTimer
                interval: 4000
                running: root.beam.show && (root.revealReason === "default" ? BeamData.query.length === 0 : (root.mode?.timeout ?? true))
                onTriggered: root.hide()
            }

            Connections {
                target: root.blob

                function onEChanged() {
                    if (!root.blob || root.blob.open || root.blob.e !== 0)
                        return;
                    stack.clear();
                    root._lastContent = "";
                    root.revealReason = "default";
                    root.beam.reason = "default";
                }
            }

            Connections {
                target: root.beam

                function onReasonChanged() {
                    if (root.reveal)
                        root.revealReason = root.beam.reason || "default";
                }
            }

            Connections {
                target: Exclusions

                function onEdgeWheel(side, wheel) {
                    const delta = wheel.angleDelta.y;
                    if (side !== root.liveSide || !delta)
                        return;
                    wheel.accepted = true;
                    const open = (side === "top") === (delta > 0);
                    open ? root.openMode(root.beam.reason) : root.hide();
                }

                function onEdgeDropped(side, drop) {
                    if (side !== root.liveSide || !drop?.hasUrls || !drop.urls.length)
                        return;
                    const urls = drop.urls.map(u => u.toString());
                    if (urls[0].startsWith("file://"))
                        Mem.states.sidebar.shelf.filePaths = [...Mem.states.sidebar.shelf.filePaths, ...urls];
                    else
                        NoonUtils.runDownloader(urls[0]);
                }
            }

            BeamPopup {
                id: popup
                anchorItem: content
                side: root.liveSide ?? root.dockSide
                inhibit: root.dragging || root.detached
                reveal: root.reveal
            }

            StyledStackView {
                id: stack
                anchors.centerIn: parent
                implicitWidth: Math.max(0, currentItem?.contentItem?.width ?? currentItem?.implicitWidth ?? 0)
                implicitHeight: Math.max(0, currentItem?.contentItem?.height ?? currentItem?.implicitHeight ?? 0)
                onCurrentItemChanged: root.applyContent(currentItem)
            }
        }
    }
}
