import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

BarGroup {
    id: root

    readonly property bool useBothWhenAvailable: Mem.options.bar.statusIcons.showTextWhenAvailable
    readonly property string batText: {
        const base = Math.round(BatteryService.percentage * 100);
        const charge = (Mem.options.bar.statusIcons.batteryMode !== "both" && BatteryService.isPluggedIn) ? "*" : "";
        return base + charge;
    }

    readonly property var content: [
        {
            id: "update",
            icon: "update",
            visible: PackagesService.pkgsToUpdate.length > 0,
            tooltip: "Updates Available \n" + PackagesService.pkgsToUpdate.join("\n"),
            action: () => PackagesService.updatePackages(),
            text: PackagesService.pkgsToUpdate.length
        },
        {
            id: "record",
            icon: "radio_button_checked",
            visible: RecordingService.isRecording,
            dialog: "Record",
            tooltip: "Recording " + RecordingService.getFormattedDuration()
        },
        {
            id: "mute",
            icon: "volume_off",
            visible: AudioService.sink?.audio.muted
        },
        {
            id: "battery",
            visible: BatteryService?.available ?? false,
            icon: BatteryService?.materialIcon ?? "",
            mode: Mem?.options?.bar?.statusIcons?.batteryMode,
            text: root.batText,
            hoverItem: (root.vertical ? "V" : "") + "BatteryPopup"
        },
        {
            id: "silent",
            icon: "notifications_off",
            visible: Notifications.silent,
            tooltip: Notifications?.list?.length + 1 + " Notifications"
        },
        {
            id: "polkit",
            icon: "shield",
            visible: PolkitService.interactionAvailable,
            action: () => Ipc.call(["sidebar", "reveal", "Auth"]),
            tooltip: PolkitService?.flow?.message
        },
        {
            id: "overheat",
            visible: ResourcesService.stats.cpu_temp > 85,
            text: ResourcesService.stats.cpu_temp + "°",
            icon: "mode_heat",
            mode: "both"
        },
        {
            id: "bluetooth",
            dialog: "Bluetooth",
            visible: BluetoothService?.connectedDevices?.length > 0,
            icon: BluetoothService.currentDeviceIcon,
            text: () => {
                if (!BluetoothService.connectedDevices.length)
                    return "";
                const device = BluetoothService.filterConnectedDevices(BluetoothService.pairedDevices)[0];
                return Math.round(100 * (device?.battery ? device.battery : 1));
            },
            hoverItem: "BluetoothPopup"
        },
        {
            id: "network",
            icon: NetworkService.manager.materialSymbol,
            dialog: "Wifi",
            hoverItem: "NetworkPopup"
        }
    ]

    implicitWidth: grid.implicitWidth + Padding.huge
    implicitHeight: grid.implicitHeight + Padding.huge

    GridLayout {
        id: grid

        anchors.centerIn: parent
        rows: verticalMode ? 4 : 1
        columns: verticalMode ? 1 : 4
        rowSpacing: verticalMode ? Padding.small : 0
        columnSpacing: verticalMode ? 0 : Padding.small

        Repeater {
            model: ScriptModel {
                values: root.content.filter(item => {
                    const isVisible = item.visible ?? true;
                    const isEnabled = Mem.options.bar.statusIcons.enabledStatusIcons.includes(item.id);
                    return isEnabled && isVisible;
                })
            }

            delegate: StatusIcon {
                id: iconItem

                required property var modelData
                required property int index
                readonly property int aPadding: useBg ? Padding.massive : Padding.small
                readonly property string hoverSource: modelData.hoverItem && !modelData.tooltip ? modelData.hoverItem : modelData.tooltip ? "TooltipPopup" : ""
                property bool hoverLoaded: false

                useBg: root.active
                implicitHeight: isVertical ? grid.implicitHeight + aPadding : root.height - Padding.large
                implicitWidth: !isVertical ? grid.implicitWidth + aPadding : root.width - Padding.large
                icon: modelData?.icon ?? ""
                mode: (root.useBothWhenAvailable && modelData.text && !modelData.mode) ? "both" : modelData?.mode ?? "symbol"
                isVertical: root.vertical
                Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter
                text: typeof modelData.text === "function" ? (modelData.text() ?? "") : (modelData.text ?? "")

                MouseArea {
                    id: hoverArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: modelData.dialog ? Qt.PointingHandCursor : Qt.ArrowCursor

                    onContainsMouseChanged: {
                        if (containsMouse && iconItem.hoverSource && !iconItem.hoverLoaded)
                            iconItem.hoverLoaded = true;
                    }

                    onClicked: {
                        if (modelData.dialog) {
                            Globals.main.dialogs.current = modelData.dialog;
                            Ipc.call(["sidebar", "reveal", "Notifs"]);
                        } else {
                            modelData.action?.();
                        }
                    }

                    Loader {
                        active: iconItem.hoverLoaded && iconItem.hoverSource !== ""
                        source: iconItem.hoverSource ? Qt.resolvedUrl(iconItem.hoverSource + ".qml") : ""
                        onLoaded: {
                            if (!item)
                                return;
                            if ("hoverTarget" in item)
                                item.hoverTarget = hoverArea;
                            if ("text" in item && modelData.tooltip)
                                item.text = modelData.tooltip;
                        }
                    }
                }
            }
        }
    }
}
