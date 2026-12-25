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
    property string activeState: defaultState
    property string activeSubState: ""

    readonly property string defaultState: Mem.options.beam.behavior?.defaultState ?? "launch"
    readonly property string cleanQuery: query.substring(activeState === defaultState ? 0 : (config?.prefix?.length ?? 0))
    readonly property var config: registry[activeState]
    readonly property var subConfig: config?.subStates?.[activeSubState] ?? null
    readonly property var rawBeamPlugins: PluginsManager?.beamPlugins
    readonly property var registry: Object.assign({}, mainContent, buildPlugins())
    readonly property var registryKeys: Object.keys(registry)

    onQueryChanged: {
        if (!query) {
            reset();
            return;
        }
        const [key, cfg] = Object.entries(registry).find(([, c]) => c.prefix === query[0]) ?? [];
        activeState = key || defaultState;
        activeSubState = resolveSubState(cfg, query.substring(cfg?.prefix?.length ?? 1));
        scheduleHint();
    }

    readonly property var mainContent: ({
            "ai": {
                prefix: "^",
                description: "Sends Query to AI",
                icon: "thread_unread",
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
                placeholder: "Calculate ..",
                showHint: true,
                autoComplete: true,
                hinter: () => {
                    if (!cleanQuery)
                        return "";
                    QalcService.calculate(cleanQuery, result => {
                        if (activeState === "calc")
                            activeHint = result;
                    });
                    return activeHint;
                },
                executor: () => {
                    if (QalcService.result)
                        ClipboardService.copy(QalcService.result);
                }
            },
            "translate": {
                prefix: ">",
                icon: "translate",
                description: "Translate text",
                placeholder: "Translate ..",
                showHint: true,
                autoComplete: true,
                hintInterval: 120,
                hinter: () => {
                    if (!cleanQuery.trim())
                        return "";
                    TranslatorService.translate(cleanQuery, result => {
                        if (activeState === "translate")
                            activeHint = result;
                    });
                    return activeHint;
                },
                executor: () => {
                    if (activeHint && TranslatorService._currentInputText === cleanQuery.trim()) {
                        ClipboardService.copy(activeHint);
                    } else {
                        TranslatorService.translate(cleanQuery, result => {
                            if (result)
                                ClipboardService.copy(result);
                        });
                    }
                }
            },
            "note": {
                prefix: ",",
                icon: "stylus",
                description: "Note Query",
                placeholder: "Note ..",
                showHint: false,
                hinter: () => "",
                executor: () => {
                    const separator = Mem.options.beam.behavior?.addSeparatorForNotes ? "\n - - - " : "";
                    NotesService.note(cleanQuery + separator);
                    revealSidebar("Notes");
                }
            },
            "launch": {
                prefix: ".",
                icon: "rocket_launch",
                description: "Launch An Application",
                placeholder: "Launch An Application ..",
                showHint: true,
                hinter: () => {
                    suggestedApp = cleanQuery ? findBestApp(cleanQuery.toLowerCase()) : null;
                    return suggestedApp?.name ?? "";
                },
                executor: () => {
                    if (suggestedApp)
                        DesktopEntries.byId(suggestedApp.id)?.execute();
                }
            },
            "timer": {
                prefix: "~",
                icon: "hourglass",
                description: "Creates a timer in friendly format, eg: 10m",
                placeholder: "How Long ..",
                showHint: false,
                hinter: () => "",
                executor: () => {
                    const parts = cleanQuery.trim().split(/\s+/);
                    const isAlarm = cleanQuery.includes(":");
                    const duration = TimerService.parseTimeString(parts[0]);
                    const label = parts.slice(1).join(" ") || (isAlarm ? "Alarm" : "FocusTimer");

                    if (duration > 0)
                        TimerService.addTimer(label, duration, true, true);
                    else if (isAlarm)
                        TimerService.wake(parts[0], label);

                    revealSidebar("Timers");
                }
            },
            "todo": {
                prefix: "/",
                description: "Create New task",
                icon: "task_alt",
                placeholder: "Any plans ..?",
                showHint: false,
                hinter: () => "",
                executor: () => {
                    TodoService.addTask(cleanQuery);
                    revealSidebar("Tasks");
                }
            },
            "search": {
                prefix: "?",
                description: "Search Online with Query",
                icon: "search",
                placeholder: "Wanna Search Google ..?",
                showHint: true,
                hinter: () => {
                    const all = Mem.store.services.search?.history ?? [];
                    const processed = all.map(url => ({
                                name: TextUtils.getDomain(url),
                                url: url,
                                domain: Fuzzy.prepare(url)
                            }));
                    const results = Fuzzy.go(cleanQuery.toLowerCase(), processed, {
                        all: true,
                        key: "domain",
                        limit: 1
                    });
                    return results[0]?.obj.url ?? "";
                },
                executor: () => {
                    const searchText = cleanQuery.substring(subConfig?.prefix?.length ?? 0);
                    subConfig?.exec ? subConfig.exec(searchText) : NoonUtils.searchOnline(searchText);
                },
                subStates: {
                    "search": {
                        prefix: "",
                        icon: "search",
                        searchQuery: Mem.options.networking.searchEngine
                    },
                    "yt_music": {
                        prefix: "/m",
                        description: "Search In Youtube Music Directly",
                        icon: "music_note",
                        exec: query => {
                            BeatsService.search(query);
                            const tabs = Mem.states.sidebar.tabIndexCache ?? {};
                            Mem.states.sidebar.tabIndexCache = Object.assign({}, tabs, {
                                Beats: 2
                            });
                            revealSidebar("Beats");
                        }
                    },
                    "youtube": {
                        prefix: "/y",
                        description: "Search In Youtube",
                        icon: "play_arrow",
                        exec: query => NoonUtils.open(`"https://www.youtube.com/results?search_query=${encodeURIComponent(query)}"`)
                    },
                    "spotify": {
                        prefix: "/s",
                        description: "Search In Spotify Directly",
                        icon: "music_cast",
                        searchQuery: "https://open.spotify.com/search/"
                    }
                }
            },
            "download": {
                prefix: "-",
                description: "Downloads with yt-dlp",
                icon: "download",
                placeholder: "Download ..?",
                showHint: false,
                hinter: () => "",
                executor: () => subConfig?.exec?.(cleanQuery.substring(subConfig?.prefix?.length ?? 0)),
                subStates: {
                    "download": {
                        prefix: "",
                        exec: query => NoonUtils.inlineTimer(() => {
                                Globals.main.beam.payload = query;
                                Globals.main.beam.reason = "dlp";
                                Globals.main.beam.show = true;
                            }, 500)
                    },
                    "audio_search": {
                        prefix: "?m",
                        description: "search and match query for audio",
                        icon: "music_note",
                        exec: query => DlpService.request({
                                title: query,
                                audio: true,
                                directory: BeatsService.tracksDir
                            })
                    }
                }
            }
        })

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

    readonly property var availableDefaultThemes: ({
            "primary": {
                component: "PrimaryContentView",
                canPin: true,
                ignoreRadiusComplement: false,
                radius: Rounding.silly
            },
            "secondary": {
                component: "SecondaryContentView",
                transparent: true,
                canPin: true,
                popupRadius: Rounding.huge,
                ignoreRadiusComplement: true
            },
            "tertiary": {
                haze: true,
                component: "TertiaryContentView",
                canPin: true,
                ignoreRadiusComplement: false,
                radius: Rounding.silly
            }
        })

    readonly property var contentMap: ({
            "default": availableDefaultThemes[Mem.options.beam.appearance?.theme ?? "primary"] ?? availableDefaultThemes.primary,
            "shot": {
                timeout: false,
                canPin: true,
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
        })

    function resolveSubState(cfg, remainder) {
        if (!cfg?.subStates || !remainder)
            return "";
        const keys = Object.keys(cfg.subStates);
        return keys.find(k => cfg.subStates[k].prefix && remainder.startsWith(cfg.subStates[k].prefix)) ?? keys[0] ?? "";
    }

    function matchPrefix(list, queryText) {
        const q = queryText.toLowerCase();
        return list.find(item => item.toLowerCase().startsWith(q)) ?? "";
    }

    function findBestApp(q) {
        let bestMatch = null;
        let bestScore = 0;
        for (const app of DesktopEntries.applications.values) {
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
            if (name.split(/\s+/).map(w => w[0]).join("") === q)
                score = Math.max(score, 95);
            if (score > bestScore) {
                bestScore = score;
                bestMatch = app;
            }
        }
        return bestMatch;
    }

    function reset() {
        hintTimer.stop();
        query = "";
        activeHint = "";
        activeSubState = "";
        suggestedApp = null;
        activeState = defaultState;
    }

    function getIcon() {
        return subConfig?.icon ?? config?.icon ?? "question_mark";
    }

    function getShape(shapeComp) {
        const all = shapeComp.shapes;
        return all[Math.max(0, registryKeys.indexOf(activeState)) % all.length];
    }

    function scheduleHint() {
        if (!config?.showHint) {
            hintTimer.stop();
            activeHint = "";
            return;
        }
        hintTimer.restart();
    }

    function getHint() {
        scheduleHint();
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
        for (const key in raw) {
            const p = raw[key];
            if (p.enabled === false)
                continue;
            result[key] = Object.assign({}, p, {
                hinter: wrap(p.hinter) ?? (() => ""),
                executor: wrap(p.executor) ?? (() => {})
            });
        }
        return result;
    }

    function executeCommand() {
        if (cleanQuery.length > 0)
            config?.executor?.();
    }

    function revealSidebar(cat) {
        Ipc.call(["sidebar", "reveal", cat]);
    }

    function autocomplete(hintText) {
        if (!hintText || (config?.autoComplete ?? false))
            return query;
        return activeState === defaultState ? hintText : (config?.prefix ?? "") + hintText;
    }

    Timer {
        id: hintTimer
        interval: root.config?.hintInterval ?? 50
        onTriggered: root.activeHint = root.config?.hinter ? root.config.hinter() : ""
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
