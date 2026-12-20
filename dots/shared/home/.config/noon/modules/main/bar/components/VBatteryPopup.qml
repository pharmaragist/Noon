import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    contentMargins: 0
    closeDelay: 50

    StyledRect {
        id: main
        readonly property real pct: Math.max(0, Math.min(1, BatteryService.percentage || 0))
        readonly property int pctInt: Math.round(pct * 100)

        clip: true
        anchors.centerIn: parent
        implicitWidth: 120
        implicitHeight: 300
        radius: Rounding.verylarge
        color: Colors.colLayer0

        StyledRect {
            z: 1
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            topRadius: Rounding.verylarge
            height: Math.round(main.pct * main.height)
            color: main.pctInt > 0 && main.pctInt < 15 ? Colors.colError : main.pctInt >= 85 ? Colors.colSuccess : Colors.colPrimary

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
            z: 2
            anchors.centerIn: parent
            width: parent.width - Padding.small * 2
            spacing: Padding.tiny

            Symbol {
                visible: BatteryService.isCharging
                Layout.alignment: Qt.AlignHCenter
                fill: 1
                text: "bolt"
                color: Colors.t(percentageText.color, 0.5)
                font.pixelSize: 36
            }

            StyledText {
                id: percentageText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: main.pctInt
                font: Fonts.request("numbers", 52)
                color: main.pct < 0.5 ? Colors.colOnLayer0 : main.pctInt >= 85 ? Colors.colOnSuccess : Colors.colOnPrimary

                Behavior on color {
                    ColorAnimation {
                        duration: 200
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: Colors.t(percentageText.color, 0.5)
                font: Fonts.request("title", "verylarge")
                text: {
                    if (main.pct === 1)
                        return "Complete";
                    const s = BatteryService.isCharging ? BatteryService.timeToFull : BatteryService.timeToEmpty;
                    if (!Number.isFinite(s) || s <= 0)
                        return "";
                    const h = Math.floor(s / 3600);
                    const m = Math.floor((s % 3600) / 60);
                    return h > 0 ? `${h}h, ${m}m` : `${m}m`;
                }
            }
        }
    }
}
