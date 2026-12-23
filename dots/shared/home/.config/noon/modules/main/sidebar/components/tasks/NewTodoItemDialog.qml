import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

BottomDialog {
    id: root

    readonly property bool canSubmit: inputArea.text.trim().length > 0

    baseHeight: 260
    floating: true
    enableStagedReveal: false
    bottomAreaReveal: true
    hoverHeight: 150
    color: Colors.colLayer2
    hint: false

    onShowChanged: if (show)
        inputArea.forceActiveFocus()

    function clampPart(raw, max) {
        return String(Math.min(Math.max(parseInt(raw), 1), max)).padStart(2, "0");
    }

    function addTask() {
        const name = inputArea.text.trim();
        if (!name)
            return;
        TodoService.addTask(name, false, dateInputArea.text || DateTimeService.request("d/M"));
        Qt.callLater(clear);
        root.show = false;
    }

    function clear() {
        inputArea.text = "";
        dateInputArea.text = "";
    }

    contentItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: Padding.huge
        spacing: Padding.large

        Keys.onEscapePressed: root.show = false

        PageHeader {
            title: "New Task"
        }

        MaterialTextField {
            id: inputArea
            Layout.fillWidth: true
            placeholderText: "What needs to get done?"
            Keys.onReturnPressed: root.addTask()
        }

        RLayout {
            Layout.fillWidth: true
            spacing: Padding.large

            Symbol {
                icon: "event"
                iconSize: 24
                color: Colors.colSubtext
            }

            MaterialTextField {
                id: dateInputArea
                Layout.preferredWidth: 110
                placeholderText: "DD/MM"
                maximumLength: 5
                Keys.onReturnPressed: root.addTask()

                onTextEdited: {
                    let d = text.replace(/\D/g, "").slice(0, 4);
                    if (d.length >= 2)
                        d = root.clampPart(d.slice(0, 2), 31) + d.slice(2);
                    if (d.length >= 4)
                        d = d.slice(0, 2) + root.clampPart(d.slice(2, 4), 12);
                    text = d.length > 2 ? d.slice(0, 2) + "/" + d.slice(2) : d;
                }
            }

            Spacer {}

            DialogButton {
                buttonText: "Cancel"
                onClicked: root.show = false
            }

            DialogButton {
                buttonText: "Add Task"
                enabled: root.canSubmit
                opacity: root.canSubmit ? 1 : 0.45
                onClicked: root.addTask()

                Behavior on opacity {
                    Anim {}
                }
            }
        }
    }
}
