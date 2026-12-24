import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

Scope {
    Variants {
        model: MonitorsInfo.main

        MobileBlobPanel {
            id: root

            required property var modelData
            targetScreen: modelData
            active: Globals.common.toasts.data.length > 0 || editMode
            persistKey: "toast"
            side: "right"
            length: listview.contentHeight + Padding.small * 2
            depth: Sizes.toastWidth ?? 0
            pos: (panel?.height ?? 0) - length
            lazy: true
            readonly property var model: {
                const stub = [
                    {
                        icon: "wine_bar",
                        shape: "Oval",
                        message: "Im a toast",
                        title: "Place me where you want !"
                    }
                ];
                return this.editMode ? stub : Globals.common.toasts.data;
            }
            FocusScope {
                StyledListView {
                    id: listview

                    anchors.fill: parent
                    anchors.margins: Padding.small
                    hint: false
                    verticalLayoutDirection: root.liveSide === "top" ? ListView.TopToBottom : ListView.BottomToTop
                    reuseItems: false
                    spacing: 0
                    _model: root.model
                    delegate: Toast {
                        anchors.left: parent?.left
                        anchors.right: parent?.right
                    }
                }
            }
        }
    }
}
