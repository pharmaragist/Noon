pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.modules.waffle.looks

GridLayout {
    id: root

    columns: 4

    property list<AggregatedAppCategoryModel> aggregatedCategories: [
        AggregatedAppCategoryModel {
            name: qsTr("Productivity")
            categories: ["Development", "Education", "Network", "Office"]
        },
        AggregatedAppCategoryModel {
            name: qsTr("Utilities & Tools")
            categories: ["Utility", "Science"]
        },
        AggregatedAppCategoryModel {
            name: qsTr("Creativity")
            categories: ["AudioVideo", "Graphics"]
        },
        AggregatedAppCategoryModel {
            name: qsTr("System")
            categories: ["Settings", "System"]
        },
        AggregatedAppCategoryModel {
            name: qsTr("Other")
            categories: ["Game"]
        }
    ]

    Repeater {
        model: root.aggregatedCategories
        delegate: AppCategory {
            required property var modelData
            aggregatedCategory: modelData
        }
    }

    columnSpacing: 27
    rowSpacing: 12
    component AppCategory: Item {
        id: categoryItem
        property AggregatedAppCategoryModel aggregatedCategory
        implicitWidth: categoryLayout.implicitWidth
        implicitHeight: categoryLayout.implicitHeight
        ColumnLayout {
            id: categoryLayout
            anchors.fill: parent
            spacing: 4

            AppCategoryGrid {
                id: categoryGrid
                Layout.fillWidth: true
                aggregatedCategory: categoryItem.aggregatedCategory
            }

            WButton {
                id: categoryButton
                Layout.fillWidth: true
                implicitHeight: 32

                contentItem: WText {
                    id: categoryButtonText
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: categoryItem.aggregatedCategory.name
                }
                onClicked: {
                    categoryGrid.openCategoryFolder();
                }
            }
        }
    }
}
