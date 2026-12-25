import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.common.utils
import qs.services

SidebarItemContainer {
    id: root

    readonly property var res: ResourcesService.stats

    ListModel {
        id: sectionsModel
    }

    onResChanged: syncSections()
    Component.onCompleted: syncSections()

    function gb(bytes) {
        if (bytes)
            return (bytes / 1073741824).toFixed(1);
    }

    function item(label, value, text, subtitle = "") {
        return {
            label,
            value,
            text,
            subtitle
        };
    }

    function fanText(rpm, percent) {
        return rpm > 0 ? `${rpm} RPM` : `${percent.toFixed(0)}%`;
    }

    function syncList(model, items) {
        for (let i = 0; i < items.length; i++) {
            model.set(i, items[i]);
        }
        while (model.count > items.length) {
            model.remove(model.count - 1);
        }
    }

    function syncSections() {
        const r = root.res;
        if (!r || r.cpu_percent === undefined) {
            sectionsModel.clear();
            return;
        }

        const cpuItems = [item("Usage", r.cpu_percent / 100, `${r.cpu_percent.toFixed(1)}%`)];
        if (r.cpu_temp > 0) {
            cpuItems.push(item("Temperature", Math.min(r.cpu_temp / 100, 1), `${r.cpu_temp.toFixed(1)} °C`));
        }
        if (r.cpu_total_freq_ghz > 0) {
            cpuItems.push(item("Clock", Math.min(r.cpu_freq_ghz / r.cpu_total_freq_ghz, 1), `${r.cpu_freq_ghz.toFixed(2)} / ${r.cpu_total_freq_ghz.toFixed(2)} GHz`));
        }
        for (const fan of (r.cpu_fans ?? [])) {
            cpuItems.push(item(fan.label, fan.percent / 100, fanText(fan.has_rpm ? fan.rpm : 0, fan.percent)));
        }

        const used = r.mem_total - r.mem_available;
        const memItems = [item("RAM", r.mem_total > 0 ? used / r.mem_total : 0, `${gb(used)} / ${gb(r.mem_total)} GB`)];
        if (r.swap_total > 0) {
            const swapUsed = r.swap_total - r.swap_free;
            memItems.push(item("Swap", swapUsed / r.swap_total, `${gb(swapUsed)} / ${gb(r.swap_total)} GB`));
        }

        const sections = [
            {
                title: "CPU",
                items: cpuItems
            },
            {
                title: "Memory",
                items: memItems
            }
        ];

        if (r.disks?.length > 0) {
            sections.push({
                title: "Storage",
                items: r.disks.map(d => item(d.mount, d.total > 0 ? d.used / d.total : 0, `${gb(d.used)} / ${gb(d.total)} GB`, d.type.toUpperCase()))
            });
        }

        for (const gpu of (r.gpus ?? [])) {
            const gpuItems = [item("Utilization", gpu.utilization / 100, `${gpu.utilization.toFixed(1)}%`)];
            if (gpu.temperature > 0) {
                gpuItems.push(item("Temperature", Math.min(gpu.temperature / 100, 1), `${gpu.temperature.toFixed(1)} °C`));
            }
            if (gpu.memory_total > 0) {
                gpuItems.push(item("VRAM", gpu.memory_used / gpu.memory_total, `${gpu.memory_used.toFixed(0)} / ${gpu.memory_total.toFixed(0)} MB`));
            }
            if (gpu.power_draw > 0) {
                const hasLimit = gpu.power_limit > 0;
                gpuItems.push(item("Power", hasLimit ? Math.min(gpu.power_draw / gpu.power_limit, 1) : 0, hasLimit ? `${gpu.power_draw.toFixed(1)} / ${gpu.power_limit.toFixed(1)} W` : `${gpu.power_draw.toFixed(1)} W`));
            }
            if (gpu.has_fan) {
                gpuItems.push(item("Fan", gpu.fan_percent / 100, fanText(gpu.fan_rpm, gpu.fan_percent)));
            }
            sections.push({
                title: gpu.name,
                items: gpuItems
            });
        }

        for (let i = 0; i < sections.length; i++) {
            const sec = sections[i];
            if (i < sectionsModel.count) {
                sectionsModel.setProperty(i, "title", sec.title);
                syncList(sectionsModel.get(i).items, sec.items);
            } else {
                sectionsModel.append({
                    title: sec.title,
                    items: sec.items
                });
            }
        }
        while (sectionsModel.count > sections.length) {
            sectionsModel.remove(sectionsModel.count - 1);
        }
    }

    StyledListView {
        anchors {
            fill: parent
            leftMargin: Padding.large
            rightMargin: Padding.large
            bottomMargin: Padding.normal
        }
        spacing: Padding.normal
        clip: true
        hint: true
        model: sectionsModel

        delegate: ResourceCard {
            required property string title
            required property ListModel items

            width: ListView.view.width
            cardTitle: title

            Repeater {
                model: items
                delegate: ColumnLayout {
                    required property string subtitle
                    required property string label
                    required property real value
                    required property string text

                    Layout.fillWidth: true
                    Layout.bottomMargin: subtitle !== "" ? 4 : 0
                    spacing: 0

                    StyledText {
                        text: subtitle
                        visible: text !== ""
                        color: Colors.m3.m3onSurfaceVariant
                        font: Fonts.request("main", Fonts.sizes.verysmall, {
                            weight: Font.Medium
                        })
                        elide: Text.ElideMiddle
                        opacity: 0.7
                    }

                    ResourceBar {
                        title: label
                        value: parent.value
                        valueText: text
                    }
                }
            }
        }
    }

    component ResourceCard: StyledRect {
        id: cardRoot
        default property alias content: cardLayout.data
        property string cardTitle: ""

        radius: Rounding.large
        color: Colors.colLayer2
        implicitHeight: cardLayout.implicitHeight + Padding.verylarge * 2

        ColumnLayout {
            id: cardLayout
            anchors.fill: parent
            anchors.margins: Padding.verylarge
            spacing: Padding.small

            StyledText {
                text: cardRoot.cardTitle
                visible: text.length > 0
                Layout.bottomMargin: Padding.verysmall
                font: Fonts.request("main", Fonts.sizes.small, {
                    weight: Font.Black,
                    letterSpacing: 1.1
                })
                color: Colors.m3.m3onSurfaceVariant
                opacity: 0.8
            }
        }
    }

    component ResourceBar: RLayout {
        id: barRoot
        property alias title: labelItem.text
        property real value: 0
        property string valueText: ""

        Layout.fillWidth: true
        Layout.preferredHeight: 36
        spacing: Padding.huge

        StyledText {
            id: labelItem
            Layout.preferredWidth: 80
            font.pixelSize: Fonts.sizes.normal
            color: Colors.colOnLayer2
        }

        StyledText {
            text: barRoot.valueText
            color: Colors.m3.m3onSurfaceVariant
            font: Fonts.request("main", Fonts.sizes.small, {
                weight: Font.Medium
            })
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: 110
        }

        StyledProgressBar {
            valueBarHeight: 6
            Layout.fillWidth: true
            value: barRoot.value
        }
    }
}
