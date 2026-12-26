pragma Singleton
pragma ComponentBehavior: Bound

import qs.common
import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property var store: Mem.states.services.tasks
    readonly property var list: store.tasks
    readonly property var pending: list.filter(task => !isDone(task))
    readonly property var done: list.filter(task => isDone(task))
    readonly property real progress: list.length === 0 ? 0 : done.length / list.length

    function isDone(task) {
        return Boolean(task?.done ?? (task?.status === 3));
    }

    function _parse(text) {
        const tags = [];
        const content = text.replace(/#(\w+)/g, (_, tag) => {
            if (!tags.includes(tag))
                tags.push(tag);
            return "";
        }).replace(/\s+/g, " ").trim();
        return { content, tags };
    }

    function _update(index, patch) {
        if (index < 0 || index >= store.tasks.length)
            return;
        const updated = store.tasks.slice();
        updated[index] = Object.assign({}, updated[index], patch);
        store.tasks = updated;
    }

    function addTask(desc, done = false, due = DateTimeService.request("d/M")) {
        const trimmed = desc.trim();
        if (!trimmed.length)
            return;
        const { content, tags } = _parse(trimmed);
        const updated = store.tasks.slice();
        const match = content.match(/\[([0-9]+)-([0-9]+)\]/);

        if (match) {
            const start = parseInt(match[1], 10);
            const end = parseInt(match[2], 10);
            for (let i = start; i <= end; i++) {
                updated.push({
                    content: content.replace(/\[[0-9]+-[0-9]+\]/, i),
                    done: Boolean(done),
                    due,
                    tags
                });
            }
        } else {
            updated.push({
                content,
                done: Boolean(done),
                due,
                tags
            });
        }
        store.tasks = updated;
    }

    function editItem(index, newContent) {
        if (!newContent)
            return;
        _update(index, _parse(newContent));
    }

    function setDone(index, done) {
        _update(index, { done: Boolean(done) });
    }

    function toggle(index) {
        if (index < 0 || index >= store.tasks.length)
            return;
        setDone(index, !isDone(store.tasks[index]));
    }

    function deleteItem(index) {
        if (index < 0 || index >= store.tasks.length)
            return;
        const updated = store.tasks.slice();
        updated.splice(index, 1);
        store.tasks = updated;
    }

    function removeDone() {
        store.tasks = store.tasks.filter(task => !isDone(task));
    }

    function getTasksByTag(tag) {
        return list.filter(task => task.tags?.includes(tag));
    }

    function formatTasks() {
        if (!list?.length)
            return "No Current Tasks";

        const section = (title, items) => {
            if (!items.length)
                return "";
            const lines = items.map(task => {
                const tagStr = task.tags?.length ? ` [${task.tags.join(", ")}]` : "";
                return `${list.indexOf(task)}. ${task.content}${tagStr}`;
            });
            return `## ${title} (${items.length})\n${lines.join("\n")}\n\n`;
        };

        return `Current tasks:\n\n${section("Pending", pending)}${section("Done", done)}`;
    }
}
