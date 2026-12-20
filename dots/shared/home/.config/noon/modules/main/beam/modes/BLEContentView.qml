import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.utils
import qs.common.widgets

ContentViewItem {
    id: root

    readonly property var device: payload?.device ?? null
    readonly property string deviceName: device ? (device.deviceName || device.name || device.address || "Unknown Device") : "Unknown Device"

    readonly property var deviceTable: [
        {
            name: "Headphone",
            candidates: ["headphone", "airpod", "bud", "ear"]
        },
        {
            name: "Headset",
            candidates: ["headset", "mic"]
        },
        {
            name: "Speaker",
            candidates: ["speaker"]
        }
    ]

    readonly property var deviceInfo: {
        if (!device)
            return null;
        const str = ((device.name || device.deviceName || "") + " " + (device.icon || "")).toLowerCase();
        return deviceTable.find(cat => cat.candidates.some(i => str.includes(i))) ?? null;
    }

    readonly property string badgeName: {
        if (!device || !badgesList.results)
            return "";
        const lower = root.deviceName.toLowerCase();
        return badgesList.results.find(i => {
            const dot = i.lastIndexOf(".");
            const base = (dot > 0 ? i.slice(0, dot) : i).toLowerCase();
            return lower.includes(base);
        }) ?? "";
    }

    readonly property string badgePath: badgeName ? (badgesList.folder + "/" + badgeName) : ""

    FolderListModel {
        id: badgesList
        readonly property var results: getArray("fileName")
        folder: "file://" + Paths.assets + "/devices"
        showDirs: false
        showFiles: true
        nameFilters: NameFilters.picture
    }
    Item {
        width: 740
        height: 210
        anchors.centerIn: parent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Padding.veryhuge

            spacing: Padding.massive

            StyledIconImage {
                visible: root.badgeName !== ""
                implicitSize: 180
                source: root.badgePath
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                spacing: Padding.large

                PageHeader {
                    Layout.fillWidth: true
                    title: root.deviceName
                    subTitle: root.payload?.auth === "confirm" ? "PIN: " + (root.payload?.passkey ?? "") : (root.deviceInfo?.name ?? "")
                }

                Spacer {}

                RowLayout {
                    Layout.alignment: Qt.AlignBottom | Qt.AlignRight
                    Layout.topMargin: Padding.normal
                    spacing: Padding.normal

                    DialogButton {
                        buttonText: "Cancel"
                        toggled: false
                        releaseAction: () => {
                            Qt.callLater(() => root.dismiss());
                            root.payload?.onCanceled?.();
                        }
                    }

                    DialogButton {
                        buttonText: root.payload?.acceptText ?? "Connect"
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
    }
}
