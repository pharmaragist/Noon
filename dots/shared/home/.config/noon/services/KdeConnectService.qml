pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Qt.labs.platform
import Quickshell
import Noon.DBus

import qs.common
import qs.common.utils
import qs.common.widgets
import qs.common.functions

Singleton {
    id: root

    readonly property var store: Mem.states.services.kdeconnect
    readonly property int selectedDeviceIndex: store.selectedDeviceIndex ?? 0
    readonly property var devices: store.connectedDevices
    readonly property string selectedDeviceName: store.connectedDevices[selectedDeviceIndex]?.name ?? ""
    readonly property var selectedDeviceId: store.connectedDevices[selectedDeviceIndex]?.id ?? -1
    readonly property bool available: daemon.available
    property var batteries: ({})

    readonly property string basePath: "/modules/kdeconnect"

    function spitErr(msg, stat = "error") {
        NoonUtils.toast({
            id: 2,
            title: "KDE Connect",
            message: msg,
            icon: "phone",
            status: stat
        });
    }

    function _pluginCall(id, plugin, method, args = [], onSuccess = undefined) {
        if (!id || id === -1)
            return;
        daemon.callAt(
            `${basePath}/devices/${id}/${plugin}`,
            `org.kde.kdeconnect.device.${plugin}`,
            method,
            args,
            onSuccess,
            (_, err) => root.spitErr(err)
        );
    }

    function getDevices() {
        if (!daemon.available)
            return;
        daemon.call("deviceNames", [true, true], names => {
            root.store.connectedDevices = Object.entries(names).map(([id, name]) => ({ id, name }));
        });
    }

    function sendFiles(id, files) {
        if (!files || !id || id === -1)
            return;

        const rawList = Array.from(files);
        const deviceName = root.devices.find(d => d.id === id)?.name ?? "";

        for (const file of rawList) {
            const raw = file.toString();
            const url = raw.startsWith("file://") ? raw : "file://" + Paths.methods.trim(raw);
            _pluginCall(id, "share", "shareUrl", [url]);
        }

        NoonUtils.toast({
            id: 2,
            title: "KDE Connect",
            icon: "phone",
            message: "Sending to " + deviceName
        });
    }

    function toggle() {
        if (!available)
            return;
        if (devices.length > 1)
            store.selectedDeviceIndex = (selectedDeviceIndex + 1) % devices.length;
        else
            getDevices();
    }

    function shareFiles(id) {
        if (!id || id === -1)
            return;
        filePickerDialog.device = id;
        filePickerDialog.open();
    }

    function ringDevice(id) {
        _pluginCall(id, "findmyphone", "ring");
    }

    function sendClipboard(id) {
        _pluginCall(id, "clipboard", "sendClipboard");
    }

    DBusProxy {
        id: daemon
        service: "org.kde.kdeconnect"
        path: root.basePath
        iface: "org.kde.kdeconnect.daemon"
        onSignalReceived: root.getDevices()
        onAvailableChanged: available ? root.getDevices() : root.store.connectedDevices = []
    }

    Instantiator {
        model: root.devices
        delegate: DBusProxy {
            required property var modelData
            service: daemon.service
            path: `${root.basePath}/devices/${modelData.id}/battery`
            iface: "org.kde.kdeconnect.device.battery"
            watchProperties: true
            onSignalReceived: refreshProperties()
            onPropsChanged: root.batteries = Object.assign({}, root.batteries, { [modelData.id]: props })
        }
    }

    FileDialog {
        id: filePickerDialog
        title: "Select files to send"
        fileMode: FileDialog.OpenFiles
        property string device: ""

        onAccepted: {
            if (!device) {
                root.spitErr("No device given");
                return;
            }
            root.sendFiles(device, filePickerDialog.files);
        }
    }
}
