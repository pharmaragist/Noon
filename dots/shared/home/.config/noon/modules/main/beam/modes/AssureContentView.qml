import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets

ContentViewItem {
    id: root

    ColumnLayout {
        width: 600
        height: 200
        spacing: 2

        PageHeader {
            Layout.fillWidth: true
            Layout.margins: Padding.huge
            title: root.payload?.title ?? ""
            subTitle: root.payload?.description ?? ""
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Padding.veryhuge

            Item {
                Layout.fillWidth: true
            }

            DialogButton {
                visible: root.payload?.canCancel ?? true
                buttonText: "Cancel"
                toggled: false
                releaseAction: () => {
                    Qt.callLater(() => root.dismiss());
                    root.payload?.onCanceled?.();
                }
            }

            DialogButton {
                buttonText: root.payload?.acceptText ?? "Accept"
                toggled: true
                colText: Colors.colOnPrimary
                releaseAction: () => {
                    Qt.callLater(() => root.dismiss());
                    root.payload?.onAccepted?.();
                }
            }
        }
    }
}
