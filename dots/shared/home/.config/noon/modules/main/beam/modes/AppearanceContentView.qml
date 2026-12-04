import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services
import qs.data

ContentViewItem {
    component ActionButton: GroupButtonWithIcon {
        Layout.fillHeight: false
        iconSize: 20
        implicitSize: 45
        buttonRadius: height / 2
        buttonRadiusPressed: height / 2
    }

    Item {
        width: content.implicitWidth + Padding.massive
        height: 70

        RowLayout {
            id: content
            anchors.centerIn: parent
            spacing: Padding.huge

            Toolbar {
                radius: height / 2
                Layout.fillHeight: true

                ToolbarTabBar {
                    tabButtonList: ThemeService?.modes ?? []
                    currentIndex: tabButtonList.findIndex(m => m.value.toLowerCase() === Mem.looks.scheme)
                    onCurrentIndexChanged: {
                        const mode = tabButtonList[currentIndex];
                        if (mode && mode.value.toLowerCase() !== Mem.looks.scheme)
                            WallpaperService.updateScheme(mode.value);
                    }
                }
            }

            ButtonGroup {
                Layout.fillHeight: true

                ActionButton {
                    materialIcon: GowallService.isBusy ? "hourglass" : "auto_fix_high"
                    enabled: !GowallService.isBusy
                    releaseAction: () => GowallService.upscaleCurrentWallpaper()
                }

                ActionButton {
                    materialIcon: !GowallService.isBusy ? "content_cut" : (GowallService.fgJob.length > 1 ? GowallService.fgJob : "hourglass")
                    releaseAction: () => GowallService.removeBackground(WallpaperService.currentWallpaper)
                }

                ActionButton {
                    materialIcon: "colorize"
                    releaseAction: () => WallpaperService.pickAccentColor()
                }
            }

            ShapeComboBox {
                id: paletteCombo
                Layout.leftMargin: Padding.normal
                triggerIcon: "palette"
                shape: "Cookie12Sided"
                model: ThemeService.palettes
                currentIndex: Math.max(0, ThemeService.palettes.findIndex(p => p.value === Mem.options.appearance.colors.palettePath))
                onActivated: index => Mem.options.appearance.colors.palettePath = model[index].path
            }

            ShapeComboBox {
                id: engineCombo
                Layout.rightMargin: Padding.normal
                shapeItem.color: Colors.colTertiary
                shapeItem.colSymbol: Colors.colOnTertiary
                triggerIcon: "auto_awesome"
                shape: "Pill"
                model: ThemeService.themes
                currentIndex: 0
                onActivated: index => GowallService.convertTheme(model[index])
            }
        }
    }
}
