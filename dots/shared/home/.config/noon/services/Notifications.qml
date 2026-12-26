pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property var states: Mem?.states?.services?.notifications ?? null
    readonly property bool silent: states?.silent ?? false
    readonly property var list: states?.list ?? []

    readonly property bool popupInhibited: silent || !(Globals.main?.canNotify ?? true)

    readonly property var popupList: list.filter(n => n.popup)
    readonly property var groupsByAppName: groupFor(list)
    readonly property var popupGroupsByAppName: groupFor(popupList)
    readonly property var appNameList: Object.keys(groupsByAppName).sort((a, b) => groupsByAppName[b].time - groupsByAppName[a].time)
    readonly property var popupAppNameList: Object.keys(popupGroupsByAppName).sort((a, b) => popupGroupsByAppName[b].time - popupGroupsByAppName[a].time)

    readonly property real maxAgeMs: 24 * 60 * 60 * 1000
    property int _idOffset: 0

    function groupFor(items) {
        const groups = {};
        for (const n of items) {
            if (!groups[n.appName])
                groups[n.appName] = {
                    appName: n.appName,
                    appIcon: n.appIcon,
                    notifications: [],
                    time: 0
                };
            groups[n.appName].notifications.push(n);
            groups[n.appName].time = Math.max(groups[n.appName].time, n.time);
        }
        return groups;
    }

    function resolveTimeout(notification) {
        const base = Mem.options.osd.timeout ?? 5000;
        const explicit = notification.expireTimeout;
        if (explicit > 0)
            return Math.max(1500, explicit);

        switch (notification.urgency) {
        case NotificationUrgency.Low:
            return Math.max(1500, Math.round(base * 0.6));
        case NotificationUrgency.Critical:
            return Math.round(base * 2);
        case NotificationUrgency.Normal:
        default:
            return base;
        }
    }

    function plainNotif(notification, id) {
        return {
            notificationId: id,
            actions: Array.from(notification.actions ?? [], a => ({
                        identifier: a.identifier,
                        text: a.text
                    })),
            appIcon: notification.appIcon ?? "",
            appName: notification.appName ?? "",
            body: notification.body ?? "",
            image: notification.image ?? "",
            summary: notification.summary ?? "",
            urgency: notification.urgency,
            time: Date.now(),
            timeout: resolveTimeout(notification),
            popup: false
        };
    }

    function serverNotif(id) {
        const i = notifServer.trackedNotifications.values.findIndex(n => n.id + root._idOffset === id);
        return i !== -1 ? notifServer.trackedNotifications.values[i] : null;
    }

    function pruneExpired() {
        if (!root.states)
            return;

        const cutoff = Date.now() - root.maxAgeMs;
        const expired = root.list.filter(n => (n.time ?? 0) < cutoff);
        if (!expired.length)
            return;

        const expiredIds = new Set(expired.map(n => n.notificationId));
        states.list = root.list.filter(n => !expiredIds.has(n.notificationId));
        notifServer.trackedNotifications.values.filter(n => expiredIds.has(n.id + root._idOffset)).forEach(n => n.dismiss());
    }

    function omitNotification(id) {
        if (root.list.some(n => n.notificationId === id && n.popup))
            states.list = root.list.map(n => n.notificationId === id ? Object.assign({}, n, {
                    popup: false
                }) : n);
    }

    function dismissNotification(id) {
        if (root.list.some(n => n.notificationId === id))
            states.list = root.list.filter(n => n.notificationId !== id);
        serverNotif(id)?.dismiss();
    }

    function dismissAllNotifications() {
        states.list = [];
        notifServer.trackedNotifications.values.forEach(n => n.dismiss());
    }

    function attemptInvokeAction(id, identifier) {
        const srv = serverNotif(id);
        const action = srv?.actions.find(a => a.identifier === identifier);
        if (action)
            action.invoke();
        dismissNotification(id);
    }

    Component.onCompleted: {
        const ids = root.list.map(n => n.notificationId);
        root._idOffset = ids.length ? Math.max(...ids) : 0;
        root.pruneExpired();
    }

    Timer {
        interval: 60 * 60 * 1000
        repeat: true
        running: true
        onTriggered: root.pruneExpired()
    }

    NotificationServer {
        id: notifServer
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            root.pruneExpired();
            const newNotif = plainNotif(notification, notification.id + root._idOffset);
            // Condition in NoonUtils
            NoonUtils.playSound("message-new-instant");

            newNotif.popup = !root.popupInhibited;
            states.list = [...root.list, newNotif];
        }
    }
}
