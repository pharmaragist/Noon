import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.common
import qs.common.widgets
import qs.services
import qs.data

ContentViewItem {
    id: root
    property string reason: ""
    readonly property bool expanded: reason !== ""

    ColumnLayout {
        width: content.implicitWidth + Padding.silly
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: Padding.normal

        Rectangle {
            id: revealer
            opacity: height > 2 ? 1 : 0
            Layout.fillWidth: true
            Layout.margins: Padding.small
            height: root.expanded ? 160 : 0
            radius: Rounding.verylarge
            color: Colors.colLayer1
            visible: opacity > 0
            Behavior on opacity {
                Anim {}
            }
            ScrollEdgeFade {
                target: list
                color: Colors.colLayer1
            }

            ListView {
                id: list
                anchors.fill: parent
                anchors.margins: Padding.large
                clip: true
                orientation: ListView.Horizontal
                spacing: Padding.large
                model: ScriptModel {
                    values: ThemeService.palettes
                }
                delegate: RippleButton {
                    required property var modelData
                    required property int index
                    readonly property var payload: try {
                        return JSON.parse(modelData.content);
                    } catch (_) {
                        console.error("Failed to Parse: " + _);
                    }
                    readonly property var colors: payload?.colors
                    function _c(name) {
                        if (modelData.name !== "auto")
                            return colors[name].dark.color;
                        else
                            return Colors.colLayer2;
                    }
                    anchors.top: parent?.top
                    anchors.bottom: parent?.bottom
                    implicitWidth: 250

                    colBackground: _c("surface_container")
                    colBackgroundHover: _c("surface_container_high")
                    colBackgroundToggled: _c("primary")
                    colBackgroundToggledHover: _c("primary")
                    colRipple: _c("primary_fixed")
                    colRippleToggled: _c("primary_container")
                    onClicked: Mem.options.appearance.colors.palettePath = modelData.path
                    buttonRadius: Rounding.veryhuge
                    contentItem: Item {
                        anchors.fill: parent
                        anchors.margins: Padding.large

                        PagePlaceholder {
                            visible: modelData.name === "auto"
                            icon: "auto_awesome"
                            iconSize: 24
                            anchors.centerIn: parent
                            title: "Auto"
                            description: "Generated from current wallpaper"
                            spacing: 0
                        }
                        ColumnLayout {
                            visible: modelData.name !== "auto"
                            anchors.fill: parent
                            spacing: 2

                            StyledText {
                                text: this.methods.camelCaseFromSnakeCase(modelData.name, true)
                                color: _c("primary")
                                font: Fonts.request("banner", 18)
                                truncate: true
                                Layout.fillWidth: true
                            }

                            StyledText {
                                truncate: true
                                text: "This is Subtitle "
                                color: _c("secondary")
                                font: Fonts.request("title", 14)
                            }

                            StyledText {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                truncate: true
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                text: `Everyone has the right to freedom of thought, conscience and religion; this right includes freedom to change his religion or belief, and freedom, either alone or in community with others and in public or private, to manifest his religion or belief in teaching, practice, worship and observance.`
                                color: _c("on_surface")
                                font: Fonts.request("main", 12)
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            id: content
            Layout.maximumHeight: 70
            spacing: Padding.huge
            Layout.margins: Padding.large

            RippleButtonWithIcon {
                implicitSize: 45
                buttonRadius: Rounding.full
                materialIcon: "expand_less"
                toggled: root.expanded
                onClicked: toggled ? root.reason = "" : root.reason = "presets"
            }

            Toolbar {
                radius: height / 2
                Layout.fillHeight: true
                enabled: Mem.options.appearance.colors.palettePath === "auto"
                ToolbarTabBar {
                    tabButtonList: ThemeService?.modes ?? []
                    currentIndex: tabButtonList.findIndex(m => m.value.toLowerCase() === Mem.options.looks.scheme)
                    onCurrentIndexChanged: {
                        const mode = tabButtonList[currentIndex];
                        if (mode && mode.value.toLowerCase() !== Mem.options.looks.scheme)
                            WallpaperService.updateScheme(mode.value);
                    }
                }
            }

            ButtonGroup {
                Layout.fillHeight: true
                color: Colors.colLayer2
                padding: Padding.small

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

    component ActionButton: GroupButtonWithIcon {
        Layout.fillHeight: false
        iconSize: 20
        implicitSize: 45
        buttonRadius: height / 2
        buttonRadiusPressed: height / 2
        layerNumber: 3
    }
}
