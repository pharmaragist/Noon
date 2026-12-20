import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    contentMargins: 38

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Padding.massive + 10

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Padding.large
            spacing: 0

            StyledText {
                text: DateTimeService.request("MMMM")
                font: Fonts.request("banner", 24)
                color: Colors.colPrimary
            }

            StyledText {
                text: DateTimeService.request("d, ddd")
                font: Fonts.request("main", 20, {
                    weight: 800
                })
                color: Colors.colSubtext
            }
        }

        StyledWrappingRect {
            color: Colors.colLayer2
            radius: Rounding.verylarge
            margin: Padding.huge
            MonthCalendar {
                Layout.fillWidth: true
                Layout.fillHeight: true
                cellSize: 28
                showHeader: false
                Layout.alignment: Qt.AlignCenter
            }
        }
    }
}
