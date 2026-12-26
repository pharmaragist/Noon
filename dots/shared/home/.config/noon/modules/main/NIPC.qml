import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.common
import qs.common.utils
import qs.common.functions
import qs.common.widgets
import qs.services
import qs.data

Scope {
    id: ipcRoot

    Connections {
        target: WakeWordService
        function onDetected(keyword) {
            noonHandler.open_live_ai();
        }
        function onExitDetected(keyword) {
            VoiceService.exitByVoice();
        }
    }

    Connections {
        target: VoiceService
        function onExitedByVoice() {
            const sidebar = Globals.main.sidebar;
            if (!sidebar)
                return;
            sidebar.pinned = false;
            sidebar.hide();
        }
    }

    Timer {
        id: pieHoldTimer
        interval: 280
        repeat: false
        property string pendingMenuId: "default"
        onTriggered: {
            const pie = Globals.main.pie;
            pie.overrideX = -1;
            pie.overrideY = -1;
            pie.holdMode = true;
            pie.menuId = pendingMenuId || "default";
            pie.show = true;
        }
    }

    NpcHandler {
        id: noonHandler
        target: "noon"

        function play_sound(sound: string) {
            NoonUtils.playSound(sound);
        }
        //* toggle_expose — show/hide the expose window overview.
        function toggle_editMode() {
            Globals.main.editMode = !Globals.main.editMode;
        }

        //* toggle_expose — show/hide the expose window overview.
        function toggle_expose() {
            Globals.main.exposeView = !Globals.main.exposeView;
        }

        function beam_translate(q: string) {
            if (!q)
                return;
            const prefix = BeamData.registry?.translate?.prefix;
            BeamData.query = prefix + " " + q;
            Globals.main.beam.show = true;
            Globals.main.beam.reason = "default";
        }

        //* reveal_beam <mode> — open beam in mode, or dismiss if same.
        // dismiss closes only; reason resets below-screen, never visibly.
        function reveal_beam(mode: string) {
            const opts = Globals.main.beam;
            if (opts.reason === mode) {
                opts.show = false;
                return;
            }

            if (mode === "music" && MediaPlayerService.players.length < 1)
                return;

            opts.show = true;
            opts.reason = mode;
        }

        //* Toggle the beam launcher overlay (resets reason to default).
        function toggle_beam() {
            const opts = Globals.main.beam;
            opts.show = !opts.show;
            Qt.callLater(() => {
                if (opts.reason !== "default")
                    opts.reason = "default";
            });
        }

        //* toggle_pie [menuId] — toggle the radial pie menu overlay.
        function toggle_pie(menuId: string) {
            const pie = Globals.main.pie;
            const target = menuId || "default";
            if (pie.show && pie.menuId === target) {
                pie.show = false;
                return;
            }
            pie.overrideX = -1;
            pie.overrideY = -1;
            pie.holdMode = false;
            pie.menuId = target;
            pie.show = true;
        }

        //* open_pie [menuId] — open radial pie menu (ideal for hold-to-open bind).
        function open_pie(menuId: string) {
            pieHoldTimer.stop();
            const pie = Globals.main.pie;
            pie.overrideX = -1;
            pie.overrideY = -1;
            pie.holdMode = true;
            pie.menuId = menuId || "default";
            pie.show = true;
        }

        //* open_pie_hold [menuId] — open radial pie after a short hold delay (280ms).
        function open_pie_hold(menuId: string) {
            pieHoldTimer.pendingMenuId = menuId || "default";
            pieHoldTimer.restart();
        }

        //* open_pie_at <menuId> <x> <y> — open radial pie menu at fixed coordinates.
        function open_pie_at(menuId: string, x: int, y: int) {
            pieHoldTimer.stop();
            const pie = Globals.main.pie;
            pie.overrideX = x;
            pie.overrideY = y;
            pie.holdMode = false;
            pie.menuId = menuId || "default";
            pie.show = true;
        }

        //* release_pie — cancel pending hold or activate hovered wedge and close.
        function release_pie() {
            if (pieHoldTimer.running) {
                pieHoldTimer.stop();
                return;
            }
            const pie = Globals.main.pie;
            if (pie.show)
                pie.releaseSeq += 1;
        }

        //* close_pie — dismiss radial pie menu without executing.
        function close_pie() {
            pieHoldTimer.stop();
            Globals.main.pie.show = false;
        }

        //* pie_settings — toggle the Pie Menu settings blob.
        function pie_settings() {
            Globals.main.pie.show = false;
            Globals.main.pie.showSettings = !Globals.main.pie.showSettings;
        }

        function open_history_tab(index: int) {
            const sidebar = Globals.main.sidebar;
            if (!sidebar)
                return;
            const content = sidebar.panelContent;
            const historyItem = content.focusItem?.contentItem;
            const currentTab = (historyItem && "selectedTabIndex" in historyItem) ? historyItem.selectedTabIndex : (Mem.states.sidebar.tabIndexCache?.History ?? 0);
            if (sidebar.selectedCategory === "History" && sidebar.show && currentTab === index) {
                sidebar.hide();
                return;
            }
            const tabs = Mem.states.sidebar.tabIndexCache ?? {};
            Mem.states.sidebar.tabIndexCache = Object.assign({}, tabs, {
                History: index
            });
            if (sidebar.selectedCategory === "History" && sidebar.show) {
                if (historyItem && "selectedTabIndex" in historyItem)
                    historyItem.selectedTabIndex = index;
            } else {
                sidebar.hoverMode = false;
                content.selectedCategory = "History";
            }
        }

        //* Toggle emoji picker tab in the History sidebar panel.
        function toggle_emoji() {
            open_history_tab(1);
        }

        //* Open sidebar on AI tab (pinned) and start live voice session.
        function open_live_ai() {
            const sidebar = Globals.main.sidebar;
            if (sidebar) {
                sidebar.hoverMode = false;
                sidebar.pinned = true;
                if (sidebar.panelContent.selectedCategory !== "AI")
                    sidebar.panelContent.changeContent("AI");
            }
            if (!VoiceService.liveActive) {
                VoiceService.startLive({
                    freshSession: false
                });
            }
        }

        //* Toggle pinned AI sidebar in live voice mode.
        function toggle_live_ai() {
            if (VoiceService.liveActive) {
                VoiceService.stopLive();
                return;
            }
            open_live_ai();
        }

        //* Toggle hands-free wake-word listener ("Hey Noon" / "OK Noon").
        function toggle_wake() {
            WakeWordService.toggle();
        }

        function enable_wake() {
            WakeWordService.setEnabled(true);
        }

        function disable_wake() {
            WakeWordService.setEnabled(false);
        }

        //* Flip bar layout between Sleek and Dynamic variants.
        function toggle_zen() {
            const prefix = BarData.isVertical ? "V" : "";
            const isSleek = (BarData.currentState?.layout ?? "").includes("Sleek");
            BarData.currentState.layout = prefix + (isSleek ? "Dynamic" : "Sleek");
        }

        //* Cycle to the next bar layout preset.
        function toggle_bar_mode() {
            BarData.toggleLayout();
        }
        //* Save current bar layout as preset by name.
        function save_bar_preset(name: string) {
            BarData.savePreset(name);
        }
        //* Load a bar preset (layout) from saved ones in config.
        function load_bar_preset(name: string, orientation: string) {
            BarData.loadPreset(name, orientation);
        }
        //* Swap bar between top/bottom (or left/right when vertical).
        function swap_bar_position() {
            BarData.swapPosition();
        }
        //* Pin/unpin beam so it stays visible.
        function toggle_beam_pin() {
            Globals.main.beam.pinned = !Globals.main.beam.pinned;
        }
        //* Full shell restart via reload script.
        function reload() {
            NoonUtils.execDetached([Paths.scripts.reloadShell]);
        }
    }

    NpcHandler {
        target: "mirsal"

        function feedBookmarks(content: string) {
            var data;
            try {
                data = JSON.parse(JSON.parse(content));
            } catch (e) {
                console.error("Failed to parse bookmarks: ", e);
                return;
            }
            Mem.states.services.bookmarks.firefoxBookmarks = data;
        }
    }
}
