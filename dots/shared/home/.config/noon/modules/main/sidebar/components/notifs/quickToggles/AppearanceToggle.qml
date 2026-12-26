import qs.common
import qs.services
import qs.common.widgets

QuickToggleButton {
    toggled: Mem.options.looks.mode === "dark"
    buttonSubtext: Mem.options.looks.autoShellMode ? "Dynamic" : "Static"
    buttonIcon: toggled ? "dark_mode" : "routine"
    buttonName: toggled ? "Dark" : "Light"
    onClicked: WallpaperService.toggleShellMode()
    dialogName: "Appearance"
}
