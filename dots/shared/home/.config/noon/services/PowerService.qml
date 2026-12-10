pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property bool enabled: BatteryService.available && PowerProfiles.hasPerformanceProfile
    readonly property int currentProfile: PowerProfiles.profile

    readonly property string currentMode: switch (currentProfile) {
        case PowerProfile.Performance:
            return "performance";
        case PowerProfile.PowerSaver:
            return "power-saver";
        default:
            return "balanced";
    }

    readonly property string icon: switch (currentProfile) {
        case PowerProfile.Performance:
            return "bolt";
        case PowerProfile.PowerSaver:
            return "eco";
        default:
            return "balance";
    }

    function switchMode() {
        if (!enabled)
            return;
        switch (currentProfile) {
            case PowerProfile.Performance:
                PowerProfiles.profile = PowerProfile.Balanced;
                break;
            case PowerProfile.Balanced:
                PowerProfiles.profile = PowerProfile.PowerSaver;
                break;
            default:
                PowerProfiles.profile = PowerProfile.Performance;
                break;
        }
    }

    function set(mode) {
        if (!enabled)
            return;
        switch (mode) {
            case "performance":
                PowerProfiles.profile = PowerProfile.Performance;
                break;
            case "power-saver":
                PowerProfiles.profile = PowerProfile.PowerSaver;
                break;
            default:
                PowerProfiles.profile = PowerProfile.Balanced;
                break;
        }
    }
}
