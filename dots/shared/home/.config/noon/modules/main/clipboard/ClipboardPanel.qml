import QtQuick
import qs.common
import qs.common.widgets
import qs.services

Variants {
    model: MonitorsInfo.focused

    BlobPanel {
        id: root

        targetScreen: modelData
        active: Globals.main.clipboard.mode.length > 0
        side: "right"
        dismissOnOutside: true
        focusable: true
        focusItem: contentWrap
        length: Sizes.clipboardSize?.height ?? 0
        depth: Sizes.clipboardSize?.width ?? 0
        pos: (panel?.height ?? 0) - length
        lazy: true

        onOpened: Qt.callLater(() => {
            content.currentItem?.focusView();
        })
        onDismissed: content.dismiss()

        FocusScope {
            id: contentWrap

            Keys.onPressed: event => {
                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                    content.showSearchBar = !content.showSearchBar;
                    content.searchInput.forceActiveFocus();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    content.dismiss();
                    event.accepted = true;
                }
            }

            ClipboardContent {
                id: content

                anchors.fill: parent
            }
        }
    }
}
