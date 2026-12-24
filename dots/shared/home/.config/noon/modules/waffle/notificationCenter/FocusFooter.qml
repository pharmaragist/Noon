pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.modules.waffle.looks

FooterRectangle {
    id: footer
    Layout.fillWidth: true
    implicitWidth: 0
    color: Looks.colors.bgPanelBody

    property int focusMinutes: 25
    readonly property var activeFocusTimer: (TimerService.timers ?? []).find(t => t.name === "Focus" && TimerService.isRunning(t)) ?? null
    readonly property bool running: activeFocusTimer !== null
    property int remainingSecs: 0

    Timer {
        interval: 1000
        repeat: true
        running: footer.running
        triggeredOnStart: true
        onTriggered: footer.remainingSecs = footer.activeFocusTimer ? Math.max(0, Math.round(TimerService.remainingTime(footer.activeFocusTimer))) : 0
    }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 16
            rightMargin: 16
            topMargin: 12
            bottomMargin: 12
        }
        spacing: 0

        SmallBorderedIconButton {
            visible: !footer.running
            icon.name: "subtract"
            onClicked: footer.focusMinutes = Math.max(5, footer.focusMinutes - 5)
        }

        WTextWithFixedWidth {
            visible: !footer.running
            implicitWidth: 81
            horizontalAlignment: Text.AlignHCenter
            color: Looks.colors.subfg
            text: qsTr("%1 mins").arg(`<font color="${Looks.colors.fg.toString()}">${footer.focusMinutes}</font>`)
        }

        SmallBorderedIconButton {
            visible: !footer.running
            icon.name: "add"
            onClicked: footer.focusMinutes = Math.min(180, footer.focusMinutes + 5)
        }

        WText {
            visible: footer.running
            font.pixelSize: Looks.font.pixelSize.large
            text: qsTr("Focusing • %1").arg(TimerService.formatTime(footer.remainingSecs))
        }

        Item {
            Layout.fillWidth: true
        }

        SmallBorderedIconAndTextButton {
            iconName: footer.running ? "stop" : "play"
            text: footer.running ? qsTr("End session") : qsTr("Focus")

            onClicked: {
                if (footer.running) {
                    TimerService.removeTimer(footer.activeFocusTimer.id);
                } else {
                    TimerService.addAndStartTimer("Focus", footer.focusMinutes * 60);
                    Globals.waffle.sidebarRightOpen = false;
                }
            }
        }
    }
}
