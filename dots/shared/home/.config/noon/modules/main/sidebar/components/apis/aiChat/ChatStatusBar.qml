import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

Item {
    id: root

    readonly property string modelLabel: Harness.currentModelName || Harness.backend
    readonly property string effortLabel: (Harness.capabilities.effort !== false && Harness.currentEffortId) ? Harness.currentEffortId : ""
    readonly property string modeLabel: (Harness.capabilities.mode !== false && Harness.currentAgentId && Harness.currentAgentId !== "default") ? Harness.currentAgentId : ""
    readonly property int ctxPct: Harness.contextPercent
    readonly property var quotaBucket: Harness.activeQuotaBucket
    readonly property bool hasCost: !quotaBucket && Harness.turnCost !== null && Harness.turnCost.amount != null && Number(Harness.turnCost.amount) > 0

    readonly property color ctxColor: {
        if (ctxPct > 85)
            return Colors.colError;
        if (ctxPct > 65)
            return "#F59E0B";
        return Colors.colPrimary;
    }

    readonly property color quotaColor: {
        const p = quotaBucket ? quotaBucket.percent : 100;
        if (p < 25)
            return Colors.colError;
        if (p < 60)
            return "#F59E0B";
        return Colors.colSuccess;
    }

    readonly property string tooltipText: {
        const lines = [];
        const tier = Harness.quota?.tier ? (" · " + Harness.quota.tier) : "";
        lines.push(Harness.backend + tier);
        if (Harness.currentModelId)
            lines.push("Model: " + (Harness.currentModelName && Harness.currentModelName !== Harness.currentModelId ? (Harness.currentModelName + " (" + Harness.currentModelId + ")") : Harness.currentModelId));
        if (Harness.contextUsage && Harness.contextUsage.size > 0) {
            const u = Number(Harness.contextUsage.used ?? 0).toLocaleString();
            const s = Number(Harness.contextUsage.size ?? 0).toLocaleString();
            lines.push(`Context: ${u} / ${s} (${ctxPct}%)`);
        }
        if (Harness.turnCost && Harness.turnCost.amount != null && Number(Harness.turnCost.amount) > 0)
            lines.push("Cost: $" + Number(Harness.turnCost.amount).toFixed(4));
        if (Harness.quota && Array.isArray(Harness.quota.groups)) {
            for (const g of Harness.quota.groups) {
                for (const b of (g.buckets ?? [])) {
                    const pct = Math.round(Number(b.remaining ?? 0) * 100);
                    const rst = Harness.formatResetDuration(b.resetAt ?? "");
                    lines.push(`${g.name} (${b.window || b.name}): ${pct}%${rst ? (" · " + rst) : ""}`);
                }
            }
        }
        return lines.join("\n");
    }

    visible: Harness._bridgeReady || Harness.currentModelId.length > 0 || ctxPct >= 0 || quotaBucket !== null
    // fillColor: hoverArea.containsMouse ? Colors.colLayer3 : Colors.colLayer2
    implicitHeight: row.implicitHeight + Padding.normal * 2
    implicitWidth: Math.min(parent ? parent.width - Padding.huge * 2 : 460, row.implicitWidth + Padding.large * 2)

    RowLayout {
        id: row
        anchors {
            fill: parent
            leftMargin: Padding.large
            rightMargin: Padding.large
            topMargin: Padding.small
            bottomMargin: Padding.small
        }
        spacing: Padding.small

        BlurredImage {
            source: Harness.modelIcon(Harness.currentModelId)
            sourceSize: Qt.size(14, 14)
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            fillMode: Image.PreserveAspectFit
            blur: false
            tintColor: Colors.colOnLayer2
            tintLevel: 1
        }

        StyledText {
            text: root.modelLabel
            font: Fonts.request("main", "small")
            color: Colors.colOnLayer2
            truncate: true
            Layout.maximumWidth: 170
        }

        StyledText {
            visible: root.effortLabel.length > 0
            text: "·"
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        StyledText {
            visible: root.effortLabel.length > 0
            text: root.effortLabel
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        StyledText {
            visible: root.modeLabel.length > 0
            text: "·"
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        StyledText {
            visible: root.modeLabel.length > 0
            text: root.modeLabel
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        StyledText {
            visible: root.ctxPct >= 0
            text: "·"
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        RowLayout {
            visible: root.ctxPct >= 0
            spacing: Padding.tiny

            StyledText {
                text: "ctx"
                font: Fonts.request("main", "small")
                color: Colors.colSubtext
            }

            StyledText {
                text: root.ctxPct + "%"
                font: Fonts.request("main", "small")
                color: root.ctxColor
            }
        }

        StyledText {
            visible: root.quotaBucket !== null
            text: "·"
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        RowLayout {
            visible: root.quotaBucket !== null
            spacing: Padding.verysmall

            Rectangle {
                Layout.preferredWidth: 8
                Layout.preferredHeight: 8
                radius: 2
                color: root.quotaColor
            }

            StyledText {
                text: root.quotaBucket ? (root.quotaBucket.percent + "%" + (root.quotaBucket.resetShort ? ("(" + root.quotaBucket.resetShort + ")") : "")) : ""
                font: Fonts.request("main", "small")
                color: root.quotaColor
            }
        }

        StyledText {
            visible: root.hasCost
            text: "·"
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }

        StyledText {
            visible: root.hasCost
            text: Harness.turnCost ? ("$" + Number(Harness.turnCost.amount).toFixed(3)) : ""
            font: Fonts.request("main", "small")
            color: Colors.colSubtext
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Harness.showStatus()
    }

    StyledToolTip {
        content: root.tooltipText
        extraVisibleCondition: hoverArea.containsMouse && root.tooltipText.length > 0
    }
}
