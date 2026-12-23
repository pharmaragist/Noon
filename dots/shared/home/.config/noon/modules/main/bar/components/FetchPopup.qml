import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root

    contentMargins: Padding.normal

    readonly property var stats: ResourcesService.stats ?? ({})
    readonly property real gib: 1073741824
    readonly property real memTotal: stats.mem_total ?? 0
    readonly property real memUsed: Math.max(0, memTotal - (stats.mem_available ?? 0))

    readonly property var tiles: [
        { icon: "memory", label: "CPU", value: `${(stats.cpu_percent ?? 0).toFixed(0)}% · ${(stats.cpu_temp ?? 0).toFixed(0)}°` },
        { icon: "developer_board", label: "Memory", value: `${(memUsed / gib).toFixed(1)} / ${(memTotal / gib).toFixed(1)} GB` },
        { icon: "schedule", label: "Uptime", value: DateTimeService.uptime },
        { icon: "window", label: "WM", value: Compositor.currentInfo?.name || "Noon" },
        { icon: "wifi", label: "Network", value: NetworkService.networkName || "" },
        {
            icon: BatteryService.isCharging ? "battery_charging_full" : "battery_full",
            label: "Battery",
            value: BatteryService.available ? `${Math.round(BatteryService.percentage * 100)}%` : ""
        }
    ].filter(tile => tile.value)

    component InfoTile: StyledRect {
        required property var modelData
        required property int index

        readonly property bool isLastOdd: index === root.tiles.length - 1 && root.tiles.length % 2 === 1

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.columnSpan: isLastOdd ? 2 : 1
        implicitHeight: tileContent.implicitHeight + Padding.normal * 2
        radius: Rounding.small
        color: Colors.colLayer2
        // bouncy: false

        ColumnLayout {
            id: tileContent

            anchors {
                fill: parent
                margins: Padding.normal
            }
            spacing: Padding.verysmall

            RowLayout {
                spacing: Padding.small

                Symbol {
                    text: modelData.icon
                    iconSize: 14
                    color: Colors.colPrimary
                }

                StyledText {
                    text: modelData.label
                    color: Colors.colOnSurfaceVariant
                    font: Fonts.request("main", "verysmall", { weight: 600 })
                }
            }

            StyledText {
                Layout.fillWidth: true
                truncate: true
                text: modelData.value
                color: Colors.colOnSurface
                font: Fonts.request("main", "small", { weight: 600 })
            }
        }
    }

    contentItem: StyledRect {
        anchors.centerIn: parent
        implicitWidth: 360
        implicitHeight: content?.implicitHeight + Padding.large * 2
        radius: Rounding.large
        color: Colors.colLayer1
        enableBorders: true
        // bouncy: false

        ColumnLayout {
            id: content

            anchors {
                fill: parent
                margins: Padding.large
            }
            spacing: Padding.normal

            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.normal

                StyledRect {
                    implicitWidth: 72
                    implicitHeight: 72
                    radius: Rounding.normal
                    color: Colors.colPrimaryContainer
                    // bouncy: false

                    StyledImage {
                        id: logo

                        anchors.centerIn: parent
                        implicitSize: 44
                        source: "file://" + Paths.assets + "/icons/" + SysInfoService.distroIcon

                        ColorOverlay {
                            anchors.fill: logo
                            source: logo
                            color: Colors.colOnPrimaryContainer
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        truncate: true
                        text: SysInfoService.username
                        color: Colors.colOnSurface
                        font: Fonts.request("title", "normal", { weight: 700 })
                    }

                    StyledText {
                        Layout.fillWidth: true
                        truncate: true
                        text: `@${SysInfoService.distroId || "linux"}`
                        color: Colors.colPrimary
                        font: Fonts.request("main", "small", { weight: 600 })
                    }

                    StyledText {
                        Layout.fillWidth: true
                        truncate: true
                        text: SysInfoService.distroName || "Unknown"
                        color: Colors.colOnSurfaceVariant
                        font: Fonts.request("main", "verysmall")
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Padding.small
                columnSpacing: Padding.small

                Repeater {
                    model: root.tiles

                    delegate: InfoTile {}
                }
            }
        }
    }
}
