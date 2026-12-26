import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.common
import qs.common.widgets

Item {
    id: root

    property int hour: clockPicker ? 12 : 0
    property int minute: 0
    property string period: "AM"
    property bool clockPicker: true

    Layout.fillWidth: true
    Layout.topMargin: Padding.large
    Layout.preferredHeight: 140

    onClockPickerChanged: {
        if (clockPicker) {
            hour = Math.max(1, Math.min(12, hour || 12));
            hourField.text = String(hour).padStart(2, '0');
        } else {
            hour = Math.max(0, Math.min(99, hour));
            hourField.text = String(hour).padStart(2, '0');
        }
    }

    RowLayout {
        anchors.fill: parent

        TimeField {
            id: hourField

            fieldPlaceholder: root.clockPicker ? "12" : "00"
            text: String(root.hour).padStart(2, '0')
            fieldValidator: IntValidator {
                bottom: root.clockPicker ? 1 : 0
                top: root.clockPicker ? 12 : 99
            }
            onTextEdited: {
                const val = parseInt(text, 10);
                if (!isNaN(val))
                    root.hour = val;
                else
                    root.hour = root.clockPicker ? 12 : 0;
            }
            onEditingFinished: {
                const min = root.clockPicker ? 1 : 0;
                const max = root.clockPicker ? 12 : 99;
                root.hour = Math.max(min, Math.min(max, root.hour));
                text = String(root.hour).padStart(2, '0');
            }
        }

        Text {
            text: ":"
            font: Fonts.request("main", Fonts.sizes.title)
            color: Colors.colOnLayer2
            opacity: 0.6
            Layout.alignment: Qt.AlignVCenter
        }

        TimeField {
            id: minuteField

            fieldPlaceholder: "00"
            text: String(root.minute).padStart(2, '0')
            fieldValidator: IntValidator {
                bottom: 0
                top: 59
            }
            onTextEdited: {
                const val = parseInt(text, 10);
                root.minute = isNaN(val) ? 0 : Math.max(0, Math.min(59, val));
            }
            onEditingFinished: {
                root.minute = Math.max(0, Math.min(59, root.minute));
                text = String(root.minute).padStart(2, '0');
            }
        }

        Text {
            text: ":"
            font: Fonts.request("main", Fonts.sizes.title)
            color: Colors.colOnLayer2
            opacity: 0.6
            Layout.alignment: Qt.AlignVCenter
            visible: root.clockPicker
        }

        TimeField {
            id: ampmField

            fieldPlaceholder: "AM"
            text: root.period
            readOnly: true
            visible: root.clockPicker

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.period = root.period === "AM" ? "PM" : "AM"
            }
        }
    }

    component TimeField: TextField {
        id: field

        property string fieldPlaceholder: ""
        property var fieldValidator: null

        Layout.preferredHeight: parent.height
        Layout.fillWidth: true
        Layout.preferredWidth: parent.width / 3
        placeholderText: fieldPlaceholder
        font: Fonts.request("numbers", 100)
        color: Colors.colOnLayer2
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        selectByMouse: true
        selectionColor: Colors.colPrimary
        selectedTextColor: Colors.m3.m3onPrimaryContainer
        placeholderTextColor: Colors.colSubtext
        validator: fieldValidator

        background: StyledRect {
            border.color: field.focus ? Colors.colPrimary : "transparent"
            border.width: 2
            implicitHeight: parent.height
            radius: Rounding.normal
            color: Colors.colLayer3

            Behavior on border.color {
                CAnim {}
            }
        }
    }
}
