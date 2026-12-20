import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.functions
import qs.common.utils
import qs.common.widgets
import qs.data
import qs.services

ContentViewItem {
    id: root

    readonly property var entries: {
        const reg = BeamData.registry;
        const out = [];
        for (const [key, cfg] of Object.entries(reg)) {
            if (!cfg.description)
                continue;
            const subs = cfg.subStates ? ObjectUtils.arrayFrom(cfg.subStates, "name").filter(i => !!i.description && i.prefix) : [];
            out.push(Object.assign({}, {
                name: key,
                subs: subs
            }, cfg));
        }
        return out;
    }

    contentItem: ColumnLayout {
        width: 900
        height: 500
        spacing: Padding.large

        PageHeader {
            Layout.fillWidth: true
            Layout.leftMargin: Padding.huge
            Layout.rightMargin: Padding.huge
            Layout.topMargin: Padding.huge
            title: "Beam Cheatsheet"
            subTitle: "Modes, prefixes, and sub-states"
        }

        StyledFlickable {
            id: flick

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: Padding.huge
            Layout.rightMargin: Padding.huge
            Layout.bottomMargin: Padding.huge
            contentWidth: width
            contentHeight: grid.implicitHeight
            clip: true

            GridLayout {
                id: grid

                width: flick.width
                columns: 3
                rowSpacing: Padding.large
                columnSpacing: Padding.large

                Repeater {
                    model: root.entries

                    delegate: StyledRect {
                        id: tile

                        required property var modelData
                        readonly property bool isDefault: modelData.name === BeamData.defaultState

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignTop
                        implicitHeight: tileBody.implicitHeight + Padding.huge * 2
                        radius: Rounding.verylarge
                        color: Colors.colLayer1

                        ColumnLayout {
                            id: tileBody

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Padding.huge
                            spacing: Padding.normal

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Padding.normal

                                MaterialShapeWrappedSymbol {
                                    implicitWidth: 38
                                    implicitHeight: 38
                                    text: tile.isDefault ? (tile.modelData.icon ?? "search") : (tile.modelData.prefix ?? "")
                                    font: Fonts.request(tile.isDefault ? "materialIcons" : "mono", 14, {
                                        weight: Font.DemiBold
                                    })
                                    _shape: tile.modelData.shape ?? "Pill"
                                    fill: 1
                                    color: tile.isDefault ? Colors.colSecondaryContainer : Colors.colPrimaryContainer
                                    colSymbol: tile.isDefault ? Colors.colOnSecondaryContainer : Colors.colOnPrimaryContainer
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    truncate: true
                                    text: methods.capitalizeFirstLetter(tile.modelData.name) ?? ""
                                    font: Fonts.request("title", 16)
                                    color: Colors.colOnLayer1
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: methods.capitalizeFirstLetter(tile.modelData.description) ?? ""
                                font: Fonts.request("reading", 12)
                                color: Colors.colSubtext
                            }

                            Flow {
                                visible: tile.modelData.subs.length > 0
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: tile.modelData.subs

                                    delegate: StyledRect {
                                        required property var modelData

                                        implicitWidth: chipTxt.implicitWidth + Padding.large
                                        implicitHeight: 22
                                        radius: Rounding.full
                                        color: Colors.colLayer2

                                        StyledText {
                                            id: chipTxt

                                            anchors.centerIn: parent
                                            text: `${modelData.prefix}  ${modelData.description}`
                                            font: Fonts.request("reading", 11)
                                            color: Colors.colOnLayer2
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
