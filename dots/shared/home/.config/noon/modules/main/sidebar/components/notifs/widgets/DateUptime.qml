import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

RowLayout {
    Layout.fillWidth: true
    Layout.minimumHeight: 50
    spacing: 0

    ShellLogo {
        Layout.leftMargin: Padding.large
        implicitSize: 50
        fill: 1
        Layout.alignment: Qt.AlignVCenter
    }

    ColumnLayout {
        spacing: 0
        Layout.alignment: Qt.AlignTop

        StyledText {
            font.pixelSize: Fonts.sizes.verylarge
            color: Colors.colOnLayer0
            text: DateTimeService.date
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: Padding.large
        }

        StyledText {
            font.pixelSize: Fonts.sizes.normal
            color: Colors.colSubtext
            text: {
                const days = Math.floor((DateTimeService.clock.date - SysInfoService.distroAge) / 86400000);
                const age = isNaN(days) ? "" : days + (days === 1 ? " day ago" : " days ago");
                return "Up for " + DateTimeService.uptime + (age ? ", " + age : "");
            }
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: Padding.large
        }
    }
}
