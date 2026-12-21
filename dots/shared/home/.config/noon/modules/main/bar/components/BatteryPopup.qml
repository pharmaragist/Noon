import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    contentMargins: 10
    closeDelay: 50

    StyledRect {
        id: main
        readonly property real pct: Math.max(0, Math.min(1, BatteryService.percentage || 0))
        readonly property int pctInt: Math.round(pct * 100)

        clip: true
        anchors.centerIn: parent
        implicitWidth: 300
        implicitHeight: 120
        radius: Rounding.verylarge
        color: Colors.colLayer0

        StyledRect {
            z: 1
            anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
            }
            rightRadius: Rounding.verylarge
            width: Math.round(main.pct * main.width)
            color: main.pctInt > 0 && main.pctInt < 15 ? Colors.colError : main.pctInt >= 85 ? Colors.colSuccess : Colors.colPrimary
        }

        RowLayout {
            z: 2
            anchors {
                left: parent.left
                leftMargin: Padding.huge
                verticalCenter: parent.verticalCenter
            }
            spacing: Padding.normal

            Symbol {
                visible: BatteryService.isCharging
                Layout.alignment: Qt.AlignVCenter
                fill: 1
                text: "bolt"
                color: Colors.t(percentageText.color, 0.5)
                font.pixelSize: 36
            }

            ColumnLayout {
                spacing: 0

                StyledText {
                    id: percentageText
                    horizontalAlignment: Text.AlignLeft
                    text: main.pctInt
                    font: Fonts.request("numbers", 52)
                    color: main.pct < 0.25 ? Colors.colOnLayer0 : main.pctInt >= 85 ? Colors.colOnSuccess : Colors.colOnPrimary

                    Behavior on color {
                        ColorAnimation {
                            duration: 200
                        }
                    }
                }

                StyledText {
                    horizontalAlignment: Text.AlignLeft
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
}
