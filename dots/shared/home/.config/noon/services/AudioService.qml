pragma Singleton
pragma ComponentBehavior: Bound
import qs.common
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire


Singleton {
    id: root

    property bool ready: Pipewire.defaultAudioSink?.ready ?? false
    property PwNode sink: Pipewire.defaultAudioSink
    property PwNode source: Pipewire.defaultAudioSource

    function friendlyDeviceName(node) {
        return node?.properties?.["device.description"] ?? node?.description ?? node?.nickname ?? node?.name ?? "Audio Device";
    }

    function appNodeDisplayName(node) {
        return node?.properties?.["application.name"] ?? node?.nickname ?? node?.name ?? "Application";
    }

    function setDefaultSink(node) {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node) {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function incrementVolume(step = 0.05) {
        if (sink?.audio)
            sink.audio.volume = Math.min(1, sink.audio.volume + step);
    }

    function decrementVolume(step = 0.05) {
        if (sink?.audio)
            sink.audio.volume = Math.max(0, sink.audio.volume - step);
    }

    signal sinkProtectionTriggered(string reason)

    PwObjectTracker {
        objects: [sink, source]
    }

    Connections {

        target: sink?.audio ?? null
        property bool lastReady: false
        property real lastVolume: 0
        function onVolumeChanged() {
            if (!lastReady) {
                lastVolume = sink.audio.volume;
                lastReady = true;
                return;
            }
            if (!Notifications.silent)
                NoonUtils.playSound("message", {
                    volume: 0.02
                })
            const opts = Mem.options.audio.protection;
            const newVolume = sink.audio.volume;
            const maxAllowedIncrease = (opts.enabled ? opts.maxAllowedIncrease : opts.maxAllowed) / 100;
            const maxAllowed = opts.maxAllowed / 100;

            if (newVolume - lastVolume > maxAllowedIncrease) {
                sink.audio.volume = lastVolume;
                root.sinkProtectionTriggered("Illegal increment");
            } else if (newVolume > maxAllowed) {
                sink.audio.volume = lastVolume;
                root.sinkProtectionTriggered("Exceeded max allowed");
            }
            lastVolume = sink.audio.volume;
        }
    }
}
