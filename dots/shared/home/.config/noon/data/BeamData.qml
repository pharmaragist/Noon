pragma Singleton
import QtQuick
import Quickshell

import qs.common
import qs.common.widgets
import qs.common.utils
import qs.common.functions
import qs.services

Singleton {
    id: root

    property string query: ""
    property string activeHint: ""
    property var suggestedApp: null
    property string activeState: defaultState ?? "launch"
    property string activeSubState: ""
    property var registry: ({})

    readonly property string defaultState: Mem.options.beam.behavior?.defaultState ?? "launch"
    readonly property string cleanQuery: query.substring(activeState === defaultState ? 0 : config?.prefix?.length)
    readonly property var config: registry[activeState]
    readonly property var subConfig: config?.subStates ? config.subStates[activeSubState] : null
    readonly property var rawBeamPlugins: PluginsManager?.beamPlugins
    readonly property TweaksData tweaksData: TweaksData {}
    readonly property list<string> availableAnimationStyles: ["slidebottom", "expo", "springPop", "glide"]
    property bool _building: false

    onDefaultStateChanged: rebuildRegistry()
    Component.onCompleted: rebuildRegistry()
    onRegistryChanged: rebuildRegistry()

    onQueryChanged: {
        if (query && query.length === 0) {
            reset();
            return;
        }
        const pair = Object.entries(registry).find(([, c]) => c.prefix === query[0]) ?? [];
        const [key, cfg] = pair;
        const remainder = query.substring(1);
        activeState = key || defaultState;
        activeSubState = !cfg?.subStates || !remainder ? "" : Object.keys(cfg.subStates).find(k => cfg.subStates[k].prefix && remainder.startsWith(cfg.subStates[k].prefix)) ?? Object.keys(cfg.subStates)[0] ?? "";
        getHint();
    }

    onRawBeamPluginsChanged: rebuildRegistry()

    readonly property var mainContent: {
        "ai": {
            prefix: "^",
            description: "Sends Query to AI",
            icon: "thread_unread",
            shape: "Ghostish",
            placeholder: "Ask Me",
            showHint: false,
            hinter: () => "",
            executor: () => {
                revealSidebar("AI");
                Ipc.call(["sidebar", "pin"]);
                Harness.sendUserMessage(query);
            }
        },
        "calc": {
            prefix: "=",
            icon: "calculate",
            description: "Calculate math expressions",
            shape: "Hexagon",
            placeholder: "Calculate ..",
            showHint: true,
            autoComplete: true,
            hinter: () => {
                if (cleanQuery.length > 0) {
                    QalcService.calculate(cleanQuery, result => {
                        if (activeState === "calc")
                            activeHint = result;
                    });
                }
                return activeHint;
            },
            executor: () => {
                if (QalcService.result)
                    ClipboardService.copy(QalcService.result);
            }
        },
        "note": {
            prefix: ",",
            icon: "stylus",
            description: "Note Query",
            shape: "Slanted",
            placeholder: "Note ..",
            showHint: false,
            hinter: () => "",
            executor: () => {
                const separator = Mem.options.beam.behavior.addSeparatorForNotes ? "\n - - - " : "";
                NotesService.note(cleanQuery + separator);
                revealSidebar("Notes");
            }
        },
        "launch": {
            prefix: ".",
            icon: "rocket_launch",
            shape: "Pentagon",
            description: "Launch An Application",
            placeholder: "Launch An Application ..",
            showHint: true,
            hinter: () => {
                if (cleanQuery === "") {
                    suggestedApp = null;
                    return "";
                }
                const allApps = [...DesktopEntries.applications.values];
                const q = cleanQuery.toLowerCase();
                let bestMatch = null;
                let bestScore = 0;
                for (let app of allApps) {
                    const name = (app.name || "").toLowerCase();
                    const genericName = (app.genericName || "").toLowerCase();
                    let score = 0;
                    if (name.startsWith(q))
                        score = 100 + (100 - name.length);
                    else if (name.includes(q))
                        score = 50;
                    if (genericName.startsWith(q))
                        score = Math.max(score, 90);
                    else if (genericName.includes(q))
                        score = Math.max(score, 45);
                    const acronym = name.split(/\s+/).map(w => w[0]).join("").toLowerCase();
                    if (acronym === q)
                        score = Math.max(score, 95);
                    if (score > bestScore) {
                        bestScore = score;
                        bestMatch = app;
                    }
                }
                suggestedApp = bestMatch;
                return bestMatch ? bestMatch.name : "";
            },
            executor: () => {
                if (suggestedApp) {
                    const entry = DesktopEntries.byId(suggestedApp.id);
                    if (entry)
                        entry.execute();
                }
            }
        },
        "timer": {
            prefix: "~",
            icon: "hourglass",
            shape: "Clover8Leaf",
            description: "Creates a timer in friendly format, eg: 10m",
            placeholder: "How Long ..",
            showHint: false,
            hinter: () => "",
            executor: () => {
                const parts = cleanQuery.trim().split(/\s+/);
                const name = cleanQuery.includes(":") ? "Alarm" : "FocusTimer";
                const duration = TimerService.parseTimeString(parts[0]);
                const rest = parts.slice(1)?.join(" ") || name;

                if (duration > 0)
                    TimerService.addTimer(rest, duration, true, true);
                else if (cleanQuery.includes(":"))
                    TimerService.wake(parts[0], rest);

                revealSidebar("Timers");
            }
        },
        "todo": {
            prefix: "/",
            description: "Create New task",
            icon: "task_alt",
            shape: "Cookie4Sided",
            placeholder: "Any plans ..?",
            showHint: false,
            hinter: () => "",
            executor: () => {
                TodoService.addTask(cleanQuery);
                revealSidebar("Todo");
            }
        },
        "search": {
            prefix: "?",
            description: "Search Online with Query",
            icon: "search",
            shape: "PixelCircle",
            placeholder: "Wanna Search Google ..?",
            showHint: true,
            hinter: query => {
                const q = cleanQuery.toLowerCase();
                const all = Mem.store.services.search?.history ?? [];
                const processed = all.map(s => ({
                            name: TextUtils.getDomain(s),
                            url: s,
                            domain: Fuzzy.prepare(s)
                        }));

                const results = Fuzzy.go(q, processed, {
                    all: true,
                    key: "domain",
                    limit: 1
                });

                return results[0]?.obj.url ?? "";
            },
            executor: () => {
                const searchUrl = subConfig?.searchQuery || Mem.options.networking.searchEngine;
                const searchText = subConfig ? cleanQuery.substring(subConfig.prefix.length) : cleanQuery;
                if (!subConfig.exec)
                    NoonUtils.searchOnline(searchText);
                else
                    subConfig.exec(searchText);
            },
            subStates: {
                "search": {
                    prefix: "",
                    icon: "search",
                    searchQuery: Mem.options.networking.searchEngine,
                    shape: "PixelCircle"
                },
                "yt_music": {
                    prefix: "/m",
                    description: "Search In Youtube Music Directly",
                    icon: "music_note",
                    shape: "Bun",
                    exec: query => {
                        BeatsService.search(query);
                        Globals.main.sidebar.setTab(2);
                        revealSidebar("Beats");
                    }
                },
                "youtube": {
                    prefix: "/y",
                    description: "Search In Youtube",
                    icon: "play_arrow",
                    shape: "Pill",
                    exec: query => {
                        const link = `https://www.youtube.com/results?search_query=${encodeURIComponent(query)}`;
                        NoonUtils.open(`"${link}"`);
                    }
                },
                "spotify": {
                    prefix: "/s",
                    description: "Search In Spotify Directly",
                    icon: "music_cast",
                    searchQuery: "https://open.spotify.com/search/",
                    shape: "Cookie7Sided"
                }
            }
        },
        "download": {
            prefix: "-",
            description: "Downloads with yt-dlp",
            icon: "download",
            shape: "Arrow",
            placeholder: "Download ..?",
            showHint: false,
            hinter: () => "",
            executor: () => {
                const prefix = subConfig?.prefix ?? "";
                const link = cleanQuery.substring(prefix.length);
                subConfig.exec(link);
            },
            subStates: {
                "download": {
                    prefix: "",
                    exec: query => {
                        NoonUtils.inlineTimer(() => {
                            Globals.main.beam.payload = query;
                            Globals.main.beam.reason = "dlp";
                            Globals.main.beam.show = true;
                            console.error(query);
                        }, 500);
                    }
                },
                "audio_search": {
                    prefix: "?m",
                    description: "search and match query for audio",
                    icon: "music_note",
                    shape: "PixelCircle",
                    exec: query => DlpService.request({
                            title: query,
                            audio: true,
                            directory: BeatsService.tracksDir
                        })
                }
            }
        },
        "tweaks": {
            prefix: "$",
            icon: "tune",
            shape: "Oval",
            description: "Search & Edit Shell Tweaks",
            placeholder: "Search Tweaks ..",
            showHint: true,
            autoComplete: true,
            hinter: () => {
                const parts = splitTweakQuery(cleanQuery);
                const matches = searchTweaks(parts.sel);
                if (matches.length === 0)
                    return "Type after $ to search tweaks — eg: blur, radius, bar";
                let text = tweakHintText(matches[0], parts.val);
                const others = matches.slice(1, 4).map(t => t.name || t.key);
                if (others.length > 0)
                    text += "\nalso: " + others.join(" · ");
                return text;
            },
            executor: () => executeTweak()
        }
    }
    readonly property var oldContent: {
        "commands": {
            prefix: ";",
            description: "Execute Bash Commands",
            icon: "keyboard_return",
            shape: "Oval",
            placeholder: "Command Master ..",
            showHint: true,
            hinter: () => {
                if (Mem.store.misc.systemCommands.length < 1)
                    NoonUtils.fetchCommands();
                const q = cleanQuery.toLowerCase();
                for (let cmd of Mem.store.misc.systemCommands) {
                    if (cmd.toLowerCase().startsWith(q))
                        return cmd;
                }
                return "";
            },
            executor: () => Quickshell.execDetached(["bash", "-c", cleanQuery])
        },
        "translate": {
            prefix: ">",
            icon: "translate",
            description: "Translate Query",
            shape: "Arrow",
            placeholder: "Translate ..?",
            showHint: true,
            autoComplete: true,
            hinter: () => {
                if (cleanQuery.length > 0) {
                    TranslatorService.translate(cleanQuery, result => {
                        if (activeState === "translate")
                            activeHint = result;
                    });
                }
                return activeHint;
            },
            executor: () => {
                if (TranslatorService.translatedText)
                    ClipboardService.copy(TranslatorService.translatedText);
            }
        },
        "ipc": {
            prefix: "!",
            description: "Launch ipc command",
            icon: "moon_stars",
            shape: "Pentagon",
            placeholder: "Just Order ..?",
            showHint: true,
            hinter: () => {
                const q = cleanQuery.toLowerCase();
                for (let cmd of Ipc.commands) {
                    if (cmd.toLowerCase().startsWith(q))
                        return cmd;
                }
                return "";
            },
            executor: () => Ipc.call(Ipc.split(cleanQuery))
        }
    }

    readonly property var applets: [
        {
            name: "music",
            visible: MediaPlayerService.players.length > 0,
            path: "applets/Music"
        },
        {
            name: "weather",
            visible: WeatherService.isReady,
            path: "applets/Weather"
        }
    ]
    readonly property var contentMap: {
        "default": getDefaultBeamOptions(),
        "shot": {
            timeout: false,
            canPin: true,
            overlay: "ScreenShotOverlay",
            component: "ScreenShotContentView"
        },
        "music": {
            dim: true,
            transparent: true,
            radius: 0,
            timeout: false,
            component: "MusicContentView"
        },
        "kb": {
            timeout: true,
            component: "KbContentView"
        },
        "hints": {
            dim: true,
            radius: Rounding.silly,
            timeout: false,
            component: "HintsContentView"
        },
        "weather": {
            dim: true,
            radius: Rounding.massive,
            timeout: false,
            component: "WeatherContentView"
        },
        "dlp": {
            dim: true,
            radius: Rounding.veryhuge,
            timeout: false,
            component: "DlpContentView"
        },
        "appearance": {
            dim: false,
            radius: Rounding.massive,
            timeout: false,
            component: "AppearanceContentView"
        },
        "tools": {
            dim: true,
            timeout: false,
            component: "QuickToolsContentView"
        },
        "dino": {
            component: "DinoContentView",
            dim: true,
            timeout: false,
            haze: true,
            radius: Rounding.huge
        },
        "assure": {
            component: "AssureContentView",
            dim: true,
            timeout: false,
            haze: true,
            radius: Rounding.huge
        },
        "ble": {
            component: "BLEContentView",
            dim: true,
            timeout: false,
            radius: Rounding.huge
        }
    }

    function reset() {
        query = "";
        activeSubState = "";
        suggestedApp = null;
        activeState = defaultState;
    }

    function getIcon() {
        if (subConfig)
            return subConfig.icon;
        return config?.icon || "question_mark";
    }

    function getShape() {
        if (subConfig)
            return MaterialShape.Shape[subConfig?.shape];
        return MaterialShape.Shape[config?.shape];
    }

    function getHint() {
        if (!config.showHint) {
            activeHint = "";
            return "";
        }
        NoonUtils.inlineTimer(() => {
            activeHint = config?.hinter ? config.hinter() : "";
        }, 50);
        return activeHint;
    }

    function buildPlugins() {
        const raw = rawBeamPlugins;
        if (!raw || Object.keys(raw).length === 0)
            return {};

        const ctx = {
            get cleanQuery() {
                return root.cleanQuery;
            },
            get activeState() {
                return root.activeState;
            },
            get activeHint() {
                return root.activeHint;
            },
            set activeHint(v) {
                root.activeHint = v;
            },
            exec: cmd => Quickshell.execDetached(["bash", "-c", cmd.replace(/\$q/g, root.cleanQuery)]),
            shell: (cmd, cb) => {
                if (root.cleanQuery === shellRunner.lastQuery)
                    return;
                shellRunner.lastQuery = root.cleanQuery;
                shellRunner.run(cmd, cb);
            }
        };

        const wrap = fn => fn ? new Function("ctx", `with(ctx){ return (${fn.replace(/%q/g, "ctx.cleanQuery")}) }`)(ctx) : null;

        const result = {};
        for (let key in raw) {
            const p = raw[key];
            const isEnabled = p.enabled === undefined ? true : p.enabled === true;
            if (!isEnabled)
                continue;
            result[key] = Object.assign({}, p, {
                hinter: wrap(p.hinter) ?? (() => ""),
                executor: wrap(p.executor) ?? (() => {})
            });
        }
        return result;
    }

    function rebuildRegistry() {
        if (_building)
            return;
        _building = true;
        let plugins = buildPlugins();
        let original = [mainContent, plugins];
        if (Mem.options.beam.behavior.enableOldContent)
            original.push(root.oldContent);
        registry = Object.assign({}, ...original);
        _building = false;
    }

    function executeCommand() {
        if (cleanQuery.length > 0 && !!config?.executor) {
            config.executor();
        }
    }

    function revealSidebar(cat) {
        Ipc.call(["sidebar", "reveal", cat]);
    }

    function autocomplete(hintText) {
        if (!hintText)
            return query;

        if (config?.autoComplete ?? false)
            return query;
        else if (activeState === defaultState)
            return hintText;
        else
            return config?.prefix + hintText;
    }

    readonly property var availableDefaultThemes: {
        "primary": {
            "component": "PrimaryContentView",
            "canPin": true,
            "ignoreRadiusComplement": false,
            "radius": Rounding.silly
        },
        "secondary": {
            "component": "SecondaryContentView",
            "transparent": true,
            "canPin": true,
            "popupRadius": Rounding.huge,
            "ignoreRadiusComplement": true
        },
        "tertiary": {
            "haze": true,
            "component": "TertiaryContentView",
            "canPin": true,
            "ignoreRadiusComplement": false,
            "radius": Rounding.silly
        }
    }

    function getDefaultBeamOptions() {
        const currentBeam = Mem.options.beam.appearance?.theme ?? "default";
        return availableDefaultThemes[(currentBeam ?? "default")];
    }
    function splitTweakQuery(q) {
        const sep = q.indexOf("=");
        return {
            sel: (sep < 0 ? q : q.substring(0, sep)).trim().toLowerCase(),
            val: sep < 0 ? "" : q.substring(sep + 1).trim()
        };
    }

    function flattenTweaks() {
        const out = [];
        for (const section of tweaksData?.tweaks ?? []) {
            for (const item of section.items ?? []) {
                if (item.visible === false)
                    continue;
                const type = item.type ?? "switch";
                if (type === "widget" || type === "field" || (!item.name && !item.key))
                    continue;
                out.push(Object.assign({}, item, {
                    type: type,
                    section: section.section ?? ""
                }));
            }
        }
        return out;
    }

    function tweakText(m) {
        return (m.name + " " + m.section + " " + (m.key ?? "") + " " + (m.hint ?? "")).toLowerCase();
    }

    function searchTweaks(sel) {
        const items = flattenTweaks();
        if (!sel)
            return items.slice(0, 8);
        const ranked = items.map(i => {
            const name = (i.name ?? "").toLowerCase();
            const text = tweakText(i);
            let score = 0;
            if (name.startsWith(sel))
                score = 100;
            else if (name.includes(sel))
                score = 80;
            else if (text.includes(sel))
                score = 50;
            return {
                item: i,
                score: score
            };
        }).filter(r => r.score > 0);
        ranked.sort((a, b) => b.score - a.score);
        return ranked.slice(0, 5).map(r => r.item);
    }

    function tweakBase(store) {
        return Mem[store || "options"] ?? Mem.options;
    }

    function getTweakValue(m) {
        return (m.key ?? "").split('.').reduce((cur, k) => cur?.[k], tweakBase(m.store));
    }

    function setTweakValue(m, value) {
        const parts = (m.key ?? "").split('.');
        const target = parts.slice(0, -1).reduce((cur, k) => cur[k] || (cur[k] = {}), tweakBase(m.store));
        target[parts[parts.length - 1]] = value;
    }

    function tweakHintText(m, val) {
        const label = (m.section ? m.section + ": " : "") + (m.name || m.key);
        const t = m.type ?? "switch";
        if (t === "action")
            return label + " — enter to run";
        const cur = getTweakValue(m);
        if (t === "switch")
            return label + ` — ${cur ? "on" : "off"} • enter toggles`;
        if (t === "combobox")
            return label + ` — ${cur} • enter` + (val ? ` sets ${val}` : ` cycles: ${(m.values ?? []).map(v => String(v?.name ?? v)).join(", ")}`);
        return label + ` — currently ${cur} • edit in Tweaks panel`;
    }

    function executeTweak() {
        const {
            sel,
            val
        } = splitTweakQuery(cleanQuery);
        if (!sel && !val)
            return;
        const m = searchTweaks(sel)[0];
        if (!m)
            return;
        const t = m.type ?? "switch";
        if (t === "action") {
            m.releaseAction?.();
            return;
        }
        if (!m.key)
            return;
        if (t === "switch")
            setTweakValue(m, val ? /^(1|true|on|yes)$/i.test(val) : !getTweakValue(m));
        else if (t === "combobox") {
            const values = (m.values ?? []).map(v => v?.name ?? v);
            const idx = values.indexOf(String(getTweakValue(m)));
            const pick = val ? values.find(v => String(v).toLowerCase().includes(val.toLowerCase())) : values[idx + 1] ?? values[0];
            if (pick !== undefined)
                setTweakValue(m, pick);
        } else if (t === "spin" || t === "slider" || t === "sliderStops") {
            const num = parseFloat(val);
            if (isNaN(num))
                return;
            let v = num;
            if (m.minValue !== undefined)
                v = Math.max(m.minValue, v);
            if (m.maxValue !== undefined)
                v = Math.min(m.maxValue, v);
            if (m.stepValue)
                v = Math.round(v / m.stepValue) * m.stepValue;
            setTweakValue(m, t === "spin" ? Math.round(v) : v);
        } else {
            setTweakValue(m, val);
        }
        getHint();
    }

    Process {
        id: shellRunner

        property string data: ""
        property var pendingCb: null
        property string lastQuery: ""

        function run(cmd, cb) {
            if (running)
                running = false;
            data = "";
            pendingCb = cb ?? null;
            command = ["bash", "-c", cmd.replace(/\$q/g, root.cleanQuery)];
            running = true;
        }

        stdout: SplitParser {
            onRead: data => shellRunner.data += data + "\n"
        }

        onExited: {
            const out = data.trim();
            root.activeHint = out;
            if (pendingCb)
                pendingCb(out);
            pendingCb = null;
            data = "";
        }
    }
}
