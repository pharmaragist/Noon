import QtQuick
import QtQuick.Layouts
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
        readonly property var contentMap: BeamData?.contentMap ?? ({})
        readonly property bool topMode: false
        readonly property bool reveal: Globals.main.beam.show || Globals.main.beam.pinned
        property string revealReason: "default"
        property url _lastContent: ""
        readonly property var mode: contentMap[revealReason]
        readonly property url contentSource: Qt.resolvedUrl("modes/" + (mode?.component ?? "ContentViewItem") + ".qml")

        active: reveal
        // side: topMode ? "top" : "bottom"
        targetScreen: modelData
        dismissOnOutside: Globals.main.beam.show && !Globals.main.beam.pinned && (Globals.main.beam?.payload?.canDismiss ?? true)
        depth: Math.max(0, Math.max(stack.width, popup.visible ? popup.width : 0))
        length: Math.max(0, contentCol.implicitHeight)
        style: Mem.options.beam.appearance?.style ?? "bulge"
        dimAround: mode?.dim ? 0.5 : 0
        persistKey: "beam"

        function loadContent() {
            if (!reveal || contentSource.toString() === "" || contentSource === _lastContent)
                return;
            _lastContent = contentSource;
            stack.currentItem ? stack.replace(contentSource) : stack.push(contentSource);
        }

        function applyContent(item) {
            if (!item)
                return;
            if (Globals.main.beam.show && "focusItem" in item)
                item.focusItem.forceActiveFocus();
            item.popup = popup;
            if (!(mode?.when ?? false) || !mode?.target)
                return;
            const parts = mode.target.split(".");
            const prop = parts.pop();
            eval(parts.join("."))[prop] = Qt.binding(() => mode?.when ?? false);
        }

        function hide() {
            if (Globals.main.beam?.payload?.canDismiss ?? true)
                Globals.main.beam.show = false;
        }

        function openMode(reason) {
            const target = reason || "default";
            if (!(contentMap[target]?.enabled ?? true))
                return;
            Globals.main.beam.reason = target;
            Globals.main.beam.show = true;
        }

        onRevealChanged: {
            if (!reveal)
                return;
            revealReason = Globals.main.beam.reason || "default";
            loadContent();
        }
        onContentSourceChanged: loadContent()
        onDismissed: hide()
        onOpened: applyContent(stack.currentItem)

        property Connections beamWatch: Connections {
            target: Globals.main.beam
            function onReasonChanged() {
                if (root.reveal)
                    root.revealReason = Globals.main.beam.reason || "default";
            }
        }

        property Connections clearWatch: Connections {
            target: root.blob
            function onEChanged() {
                if (!root.blob || root.blob.open || root.blob.e !== 0)
                    return;
                stack.clear();
                root._lastContent = "";
                root.revealReason = "default";
                Globals.main.beam.reason = "default";
            }
        }

        property Connections exclusionsWatch: Connections {
            target: Exclusions

            function onEdgeWheel(side, wheel) {
                if (side !== root.side)
                    return;
                wheel.accepted = true;
                if (wheel.angleDelta.y === 0)
                    return;
                const openWheel = root.topMode ? wheel.angleDelta.y > 0 : wheel.angleDelta.y < 0;
                if (wheel.modifiers === Qt.ControlModifier)
                    root.openMode(openWheel ? "appearance" : "default");
                else if (openWheel)
                    root.openMode(Globals.main.beam.reason);
                else
                    root.hide();
            }

            function onEdgeDropped(side, drop) {
                if (side !== root.side || !drop?.hasUrls || drop.urls.length === 0)
                    return;
                const urls = drop.urls.map(u => u.toString());
                if (urls[0].startsWith("file://"))
                    Mem.states.sidebar.shelf.filePaths = [...Mem.states.sidebar.shelf.filePaths, ...urls];
                else
                    NoonUtils.runDownloader(urls[0]);
            }
        }

        property Timer autoHideTimer: Timer {
            interval: 4000
            running: Globals.main.beam.show && (root.revealReason === "default" ? BeamData.query.length === 0 : (root.mode?.timeout ?? true))
            onTriggered: root.hide()
        }

        ColumnLayout {
            id: contentCol

            BeamPopup {
                id: popup
                reveal: root.reveal && root.revealReason === "default" && BeamData.activeHint.length > 0
            }

            StyledStackView {
                id: stack
                Layout.alignment: Qt.AlignBottom
                Layout.preferredWidth: Math.max(0, currentItem?.contentItem?.width ?? currentItem?.implicitWidth ?? 0)
                Layout.preferredHeight: Math.max(0, currentItem?.contentItem?.height ?? currentItem?.implicitHeight ?? 0)
                onCurrentItemChanged: root.applyContent(currentItem)
            }
        }
    }
}
