pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs.common

Singleton {
    id: root

    readonly property ListModel timerModel: ListModel {}
    readonly property var timers: Mem.states.services.tasks.timers ?? []
    readonly property list<var> presets: Mem.states.services.tasks.presets

    property int _runningCount: 0
    readonly property bool hasRunningTimers: _runningCount > 0

    signal timerFinished(int timerId, string name)

    Component.onCompleted: if (Mem.ready) _load()

    Connections {
        target: Mem
        function onReadyChanged() {
            if (Mem.ready)
                root._load();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.hasRunningTimers
        onTriggered: root.checkExpired()
    }

    function reload() {
        if (Mem.ready)
            _load();
    }

    function _load() {
        timerModel.clear();
        for (const t of (Mem.states.services.tasks.timers ?? [])) {
            if (!t)
                continue;
            const dur = Math.max(0, Math.floor(Number(t.duration) || 0));
            const rem = t.remaining !== undefined ? Math.max(0, Math.floor(Number(t.remaining) || 0)) : dur;
            timerModel.append({
                id: Number(t.id),
                name: String(t.name ?? "Timer"),
                duration: dur,
                remaining: rem,
                startedIn: Number(t.startedIn) || 0.0,
                icon: String(t.icon ?? "timer")
            });
        }
        _sync(false);
        checkExpired();
    }

    function _sync(persist = true) {
        let running = 0;
        const out = [];
        for (let i = 0; i < timerModel.count; i++) {
            const t = timerModel.get(i);
            if (t.startedIn > 0)
                running++;
            if (persist)
                out.push({ id: t.id, name: t.name, duration: t.duration, remaining: t.remaining, startedIn: t.startedIn, icon: t.icon });
        }
        _runningCount = running;
        if (persist)
            Mem.states.services.tasks.timers = out;
    }

    function _indexOf(timerId) {
        for (let i = 0; i < timerModel.count; i++)
            if (timerModel.get(i).id === timerId)
                return i;
        return -1;
    }

    function isRunning(t) {
        return !!t && t.startedIn > 0;
    }

    function remainingTime(t) {
        if (!t)
            return 0;
        const base = Math.max(0, Math.floor(t.remaining !== undefined ? t.remaining : t.duration));
        return t.startedIn > 0 ? Math.max(0, base - Math.floor((Date.now() - t.startedIn) / 1000)) : base;
    }

    function addAndStartTimer(name, duration) {
        return addTimer(name, duration, false, true);
    }

    function addTimer(name, duration, isPreset = false, autoStart = true, isAlarm = false) {
        const secs = Math.floor(Number(duration) || 0);
        if (secs <= 0)
            return -1;

        const id = Mem.states.services.tasks.nextTimerId;
        Mem.states.services.tasks.nextTimerId = id + 1;

        timerModel.append({
            id: id,
            name: (name && String(name).trim()) || (isAlarm ? "Wake Alarm" : "Timer"),
            duration: secs,
            remaining: secs,
            startedIn: autoStart ? Date.now() : 0.0,
            icon: root.presets.find(p => p.duration === secs)?.icon ?? (isAlarm ? "alarm-clock-elapsed" : "timer")
        });
        _sync();

        if (autoStart)
            NoonUtils.playSound("message");
        return id;
    }

    function removeTimer(timerId) {
        const i = _indexOf(timerId);
        if (i === -1)
            return;
        timerModel.remove(i);
        _sync();
    }

    function startTimer(timerId) {
        const i = _indexOf(timerId);
        if (i === -1)
            return;
        const t = timerModel.get(i);
        if (isRunning(t) || remainingTime(t) <= 0)
            return;
        timerModel.setProperty(i, "remaining", remainingTime(t));
        timerModel.setProperty(i, "startedIn", Date.now());
        _sync();
        NoonUtils.playSound("message");
    }

    function pauseTimer(timerId) {
        const i = _indexOf(timerId);
        if (i === -1)
            return;
        const t = timerModel.get(i);
        if (!isRunning(t))
            return;
        timerModel.setProperty(i, "remaining", remainingTime(t));
        timerModel.setProperty(i, "startedIn", 0.0);
        _sync();
    }

    function resetTimer(timerId) {
        const i = _indexOf(timerId);
        if (i === -1)
            return;
        timerModel.setProperty(i, "remaining", timerModel.get(i).duration);
        timerModel.setProperty(i, "startedIn", 0.0);
        _sync();
    }

    function checkExpired() {
        const expired = [];
        for (let i = timerModel.count - 1; i >= 0; i--) {
            const t = timerModel.get(i);
            if (isRunning(t) && remainingTime(t) <= 0) {
                expired.push({ id: t.id, name: t.name });
                timerModel.remove(i);
            }
        }
        if (expired.length === 0)
            return;

        _sync();
        for (const t of expired) {
            NoonUtils.wake(`${t.name} is Done !`);
            timerFinished(t.id, t.name);
        }
    }

    function formatTime(seconds) {
        seconds = Math.max(0, Math.floor(seconds));
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        const s = seconds % 60;
        return h > 0 ? `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}` : `${m}:${String(s).padStart(2, '0')}`;
    }

    function parseTimeString(input) {
        if (!input)
            return 0;
        const s = String(input).trim().toLowerCase();
        const re = /(\d+)\s*([hms])/g;
        let total = 0;
        let m;
        while ((m = re.exec(s)) !== null)
            total += parseInt(m[1], 10) * (m[2] === "h" ? 3600 : m[2] === "m" ? 60 : 1);
        return total === 0 && /^\d+$/.test(s) ? parseInt(s, 10) * 60 : total;
    }

    function parseWakeTime(timeStr) {
        if (!timeStr)
            return null;
        const m = String(timeStr).trim().toLowerCase().match(/^(\d{1,2}):(\d{2})\s*(am|pm)?$/);
        if (!m)
            return null;

        let hour = parseInt(m[1], 10);
        const minute = parseInt(m[2], 10);
        const period = m[3];

        if (minute > 59)
            return null;
        if (period) {
            if (hour < 1 || hour > 12)
                return null;
            hour = period === "pm" ? (hour === 12 ? 12 : hour + 12) : (hour === 12 ? 0 : hour);
        } else if (hour > 23) {
            return null;
        }

        const now = new Date();
        const target = new Date(now.getTime());
        target.setHours(hour, minute, 0, 0);
        if (target <= now)
            target.setDate(target.getDate() + 1);
        return target;
    }

    function wake(timeStr, name) {
        const target = parseWakeTime(timeStr);
        if (!target)
            return -1;
        return addTimer(name || "Wake Alarm", Math.max(1, Math.ceil((target.getTime() - Date.now()) / 1000)), false, true, true);
    }
}
