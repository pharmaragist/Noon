pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Noon.DBus

import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property bool available: manager.available
    readonly property bool lockedHint: session.props.LockedHint ?? false
    readonly property bool idleHint: session.props.IdleHint ?? false
    readonly property bool linger: user.props.Linger ?? false

    property bool canSuspend: false
    property bool canHibernate: false
    property bool canReboot: false
    property bool canPowerOff: false
    property var inhibitors: []

    signal preparingForSleep(bool starting)
    signal lockRequested()
    signal unlockRequested()

    function _err(msg) {
        NoonUtils.toast({
            id: 3,
            title: "Session",
            message: msg,
            icon: "power_settings_new",
            status: "error"
        });
    }

    function _can(method, assign) {
        manager.call(method, [], res => assign(res === "yes" || res === "challenge"));
    }

    function refreshCapabilities() {
        _can("CanSuspend", v => root.canSuspend = v);
        _can("CanHibernate", v => root.canHibernate = v);
        _can("CanReboot", v => root.canReboot = v);
        _can("CanPowerOff", v => root.canPowerOff = v);
    }

    function refreshInhibitors() {
        manager.call("ListInhibitors", [], list => {
            root.inhibitors = list.map(entry => ({
                what: entry[0],
                who: entry[1],
                why: entry[2],
                mode: entry[3],
                uid: entry[4],
                pid: entry[5]
            }));
        });
    }

    function lock() {
        if (session.path)
            session.call("Lock", [], undefined, (_, err) => _err(err));
    }

    function unlock() {
        if (session.path)
            session.call("Unlock", [], undefined, (_, err) => _err(err));
    }

    function logout() {
        if (session.path)
            session.call("Terminate", [], undefined, (_, err) => _err(err));
    }

    function suspend(interactive = true) {
        manager.call("Suspend", [interactive], undefined, (_, err) => _err(err));
    }

    function hibernate(interactive = true) {
        manager.call("Hibernate", [interactive], undefined, (_, err) => _err(err));
    }

    function reboot(interactive = true) {
        manager.call("Reboot", [interactive], undefined, (_, err) => _err(err));
    }

    function rebootToFirmware(interactive = true) {
        manager.call("SetRebootToFirmwareSetup", [true], () => reboot(interactive), (_, err) => _err(err));
    }

    function powerOff(interactive = true) {
        manager.call("PowerOff", [interactive], undefined, (_, err) => _err(err));
    }

    function setLinger(enable, interactive = true) {
        const uid = user.props.UID;
        if (uid === undefined)
            return;
        manager.call(
            "SetUserLinger",
            [{ dbusType: "u", value: uid }, enable, interactive],
            undefined,
            (_, err) => _err(err)
        );
    }

    function toggleLinger() {
        setLinger(!linger);
    }

    DBusProxy {
        id: manager
        bus: DBusProxy.System
        service: "org.freedesktop.login1"
        path: "/org/freedesktop/login1"
        iface: "org.freedesktop.login1.Manager"

        onSignalReceived: (name, args) => {
            if (name === "PrepareForSleep")
                root.preparingForSleep(args[0]);
        }

        onAvailableChanged: {
            if (!available)
                return;
            call("GetSessionByPID", [{ dbusType: "u", value: 0 }], p => session.path = p);
            root.refreshCapabilities();
        }
    }

    DBusProxy {
        id: session
        bus: DBusProxy.System
        service: manager.service
        iface: "org.freedesktop.login1.Session"
        watchProperties: true

        onSignalReceived: name => {
            if (name === "Lock")
                root.lockRequested();
            else if (name === "Unlock")
                root.unlockRequested();
        }
    }

    DBusProxy {
        id: user
        bus: DBusProxy.System
        service: manager.service
        path: "/org/freedesktop/login1/user/self"
        iface: "org.freedesktop.login1.User"
        watchProperties: true
    }
}
