import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    contentMargins: 0

    onActiveChanged: console.log("active:", active, "hover:", hoverTarget?.containsMouse, hovered)
    StyledRect {
        id: main
        clip: true
        color: Colors.colLayer0
        anchors.centerIn: parent
        radius: Rounding.verylarge
        implicitWidth: 120
        implicitHeight: 300
        Connections {
            target: BatteryService
            function onIsChargingChanged() {
                console.log("charging:", BatteryService.isCharging);
            }
            function onTimeToEmptyChanged() {
                console.log("empty:", BatteryService.timeToEmpty);
            }
            function onTimeToFullChanged() {
                console.log("full:", BatteryService.timeToFull);
            }
        }
        property real pct: 0
        readonly property int pctInt: Math.round(pct * 100)

        function syncPct() {
            const raw = BatteryService?.percentage;
            if (typeof raw === "number" && Number.isFinite(raw) && raw > 0 && raw <= 1)
                pct = raw;
        }

        Component.onCompleted: syncPct()

        Connections {
            target: BatteryService
            function onPercentageChanged() {
                main.syncPct();
            }
        }

        StyledRect {
            id: progress
            z: 1
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            topRadius: Rounding.verylarge
            height: Math.round(main.pct * main.height)
            color: {
                if (main.pctInt > 0 && main.pctInt < 15)
                    return Colors.colError;
                if (main.pctInt >= 85)
                    return Colors.colSuccess;
                return Colors.colPrimary;
            }

            Behavior on height {
                Anim {
                    duration: 450
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: 200
                }
            }
        }

        ColumnLayout {
            id: centerColumn
            z: 2
            anchors.centerIn: parent
            width: parent.width - Padding.small * 2
            spacing: Padding.tiny

            Symbol {
                visible: BatteryService.isCharging
                Layout.alignment: Qt.AlignHCenter
                fill: 1
                text: "bolt"
                horizontalAlignment: Text.AlignHCenter
                color: Colors.t(percentageText.color, 0.5)
                font.pixelSize: 36
            }

            StyledText {
                id: percentageText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: main.pctInt
                font: Fonts.request("numbers", 52)
                color: {
                    if (main.pct < 0.5)
                        return Colors.colOnLayer0;
                    if (main.pctInt < 15)
                        return Colors.colError;
                    if (main.pctInt >= 85)
                        return Colors.colOnSuccess;
                    return Colors.colOnPrimary;
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Colors.t(percentageText.color, 0.5)
                font: Fonts.request("title", "verylarge")

                function formatTime(seconds) {
                    if (!Number.isFinite(seconds) || seconds <= 0)
                        return "";
                    const h = Math.floor(seconds / 3600);
                    const m = Math.floor((seconds % 3600) / 60);
                    return h > 0 ? `${h}h, ${m}m` : `${m}m`;
                }

                text: main.pct === 1 ? "Complete" : BatteryService.isCharging ? formatTime(BatteryService.timeToFull) : formatTime(BatteryService.timeToEmpty)
            }
        }
    }
}
