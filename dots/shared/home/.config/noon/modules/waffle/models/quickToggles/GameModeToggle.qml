import QtQuick

QuickToggleModel {
    id: root
    name: "Game mode"
    toggled: false
    icon: "gamepad"
    mainAction: () => {
        root.toggled = !root.toggled;
    }
    tooltipText: "Game mode"
}
