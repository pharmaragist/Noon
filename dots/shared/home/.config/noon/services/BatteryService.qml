pragma Singleton
pragma ComponentBehavior: Bound
import qs.common
import Quickshell
import Quickshell.Services.UPower
import QtQuick

Singleton {
    id: root
    readonly property bool available: UPower.displayDevice.isLaptopBattery
    readonly property var chargeState: UPower.displayDevice.state
    readonly property bool conservativeMode: !(!available || isPluggedIn || !Mem.options.battery.autoConservativeMode)
    readonly property bool isCharging: chargeState === UPowerDeviceState.Charging
    readonly property bool isPluggedIn: isCharging || chargeState == UPowerDeviceState.PendingCharge
    readonly property real percentage: Math.round((UPower.displayDevice?.percentage ?? 1) * 100) / 100
    readonly property bool allowAutomaticSuspend: Mem.options.battery.automaticSuspend
    readonly property bool isLow: available && (percentage <= Mem.options.battery.low / 100)
    readonly property bool isCritical: available && (percentage <= Mem.options.battery.critical / 100)
    readonly property bool isSuspending: available && (percentage <= Mem.options.battery.suspend / 100)

    readonly property bool isLowAndNotCharging: isLow && !isCharging
    readonly property bool isCriticalAndNotCharging: isCritical && !isCharging
    readonly property bool isSuspendingAndNotCharging: allowAutomaticSuspend && isSuspending && !isCharging

    readonly property real energyRate: UPower.displayDevice.changeRate
    readonly property real energy: UPower.displayDevice.energy
    readonly property real energyCapacity: UPower.displayDevice.energyCapacity
    readonly property string model: UPower.displayDevice.model
    readonly property real timeToEmpty: Math.floor(UPower.displayDevice.timeToEmpty / 60) * 60
    readonly property real timeToFull: Math.floor(UPower.displayDevice.timeToFull / 60) * 60
    readonly property bool useLegacyBatteryIcons: Mem.options.bar.statusIcons?.useLegacyBatteryIcons ?? false
    readonly property string materialIcon: {
        if (!root.available || root.isPluggedIn)
            return useLegacyBatteryIcons ? "electric_bolt" : "battery_android_bolt";

        const p = root.percentage * 100;
        const prefix = useLegacyBatteryIcons ? "battery_" : "battery_android_";
        if (p <= 2)
            return `${prefix}alert`;
        if (p > 95)
            return `${prefix}full`;

        const level = [5, 14, 28, 42, 56, 70].filter(t => p > t).length;
        return `${prefix}${level}${useLegacyBatteryIcons ? "_bar" : ""}`;
    }
    Connections {
        target: PowerProfiles
        function onDegradationReasonChanged() {
            const reason = PowerProfiles.degradationReason;
            if (reason === PerformanceDegradationReason.HighTemperature)
                NoonUtils.toast({
                    id: 3,
                    content: "High Temperature",
                    icon: "emergency_heat",
                    status: "warn"
                });
            if (reason === PerformanceDegradationReason.LapDetected)
                NoonUtils.toast({
                    id: 3,
                    content: "Move the laptop away from your body",
                    icon: "heat",
                    status: "warn"
                });
        }
    }

    onIsLowAndNotCharging: if (isLowAndNotCharging)
        NoonUtils.playSound("dialog-warning")
    onIsChargingChanged: if (isCharging) {
        NoonUtils.playSound("power-plug");
        NoonUtils.toast({
            id: 3,
            content: "Charging",
            icon: "battery_charging_full",
            status: "success"
        });
    } else {
        NoonUtils.playSound("power-unplug");
        NoonUtils.toast({
            id: 3,
            content: "Discharging",
            icon: "battery_error"
        });
    }
    onIsLowAndNotChargingChanged: {
        if (available && isLowAndNotCharging)
            NoonUtils.toast({
                id: 3,
                content: "Low Battery Plug in your device",
                icon: "battery_error",
                status: "warn"
            });
    }

    onIsCriticalAndNotChargingChanged: {
        if (available && isCriticalAndNotCharging)
            NoonUtils.toast({
                id: 3,
                content: "Critical Battery Percentage",
                icon: "battery_error",
                status: "error"
            });
    }

    onIsSuspendingAndNotChargingChanged: {
        if (available && isSuspendingAndNotCharging) {
            NoonUtils.execDetached(`systemctl suspend`);
        }
    }
}
