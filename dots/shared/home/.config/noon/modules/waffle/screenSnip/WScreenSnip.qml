pragma ComponentBehavior: Bound
import qs
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
Scope {
    id: root

    function dismiss() {
        Globals.waffle.regionSelectorOpen = false;
    }

    Loader {
        id: regionSelectorLoader
        active: Globals.waffle.regionSelectorOpen

        sourceComponent: WRegionSelectionPanel {
            onClosed: root.dismiss()
        }
    }

    function screenshot() {
        Globals.waffle.regionSelectorOpen = true;
    }

    function ocr() {
        Globals.waffle.regionSelectorOpen = true;
        regionSelectorLoader.item.mediaType = WRegionSelectionPanel.MediaType.Image;
        regionSelectorLoader.item.imageAction = WRegionSelectionPanel.ImageAction.CharRecognition;
    }

    function record() {
        Globals.waffle.regionSelectorOpen = true;
        regionSelectorLoader.item.mediaType = WRegionSelectionPanel.MediaType.Video;
        regionSelectorLoader.item.videoAction = WRegionSelectionPanel.VideoAction.Record;
    }

    function recordWithSound() {
        Globals.waffle.regionSelectorOpen = true;
        regionSelectorLoader.item.mediaType = WRegionSelectionPanel.MediaType.Video;
        regionSelectorLoader.item.videoAction = WRegionSelectionPanel.VideoAction.RecordWithSound;
    }

    function search() {
        Globals.waffle.regionSelectorOpen = true;
        regionSelectorLoader.item.mediaType = WRegionSelectionPanel.MediaType.Image;
        regionSelectorLoader.item.imageAction = WRegionSelectionPanel.ImageAction.Search;
    }

    IpcHandler {
        target: "region"

        function screenshot() {
            root.screenshot();
        }
        function ocr() {
            root.ocr();
        }
        function record() {
            root.record();
        }
        function recordWithSound() {
            root.recordWithSound();
        }
        function search() {
            root.search();
        }
    }

}
