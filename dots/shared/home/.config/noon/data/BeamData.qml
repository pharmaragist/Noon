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
    readonly property var subConfig: config?.subStates ? config.subStates[activeSubState] : null
    readonly property var rawBeamPlugins: PluginsManager?.beamPlugins
    readonly property list<string> availableAnimationStyles: ["slidebottom", "expo", "springPop", "glide"]
    readonly property var registry: {
        const out = Object.assign({}, mainContent, buildPlugins());
        if (Mem.options.beam.behavior.enableOldContent)
            Object.assign(out, oldContent);
        return out;
    }

    readonly property var registryKeys: Object.keys(registry)

    onQueryChanged: {
        if (!query) {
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
                description: "Launch An Application",
                placeholder: "Launch An Application ..",
                showHint: true,
                hinter: () => {
                    if (cleanQuery === "") {
                        suggestedApp = null;
                        return "";
                    }
                    const q = cleanQuery.toLowerCase();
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
                        const acronym = name.split(/\s+/).map(w => w[0]).join("");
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
                description: "Creates a timer in friendly format, eg: 10m",
                placeholder: "How Long ..",
                showHint: false,
                hinter: () => "",
                executor: () => {
                    const parts = cleanQuery.trim().split(/\s+/);
                    const name = cleanQuery.includes(":") ? "Alarm" : "FocusTimer";
                    const duration = TimerService.parseTimeString(parts[0]);
                    const rest = parts.slice(1).join(" ") || name;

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
                placeholder: "Wanna Search Google ..?",
                showHint: true,
                hinter: () => {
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
                    const searchText = subConfig ? cleanQuery.substring(subConfig.prefix.length) : cleanQuery;
                    if (!subConfig?.exec)
                        NoonUtils.searchOnline(searchText);
                    else
                        subConfig.exec(searchText);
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
                            Globals.main.sidebar.setTab(2);
                            revealSidebar("Beats");
                        }
                    },
                    "youtube": {
                        prefix: "/y",
                        description: "Search In Youtube",
                        icon: "play_arrow",
                        exec: query => {
                            const link = `https://www.youtube.com/results?search_query=${encodeURIComponent(query)}`;
                            NoonUtils.open(`"${link}"`);
                        }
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
                executor: () => {
                    const prefix = subConfig?.prefix ?? "";
                    subConfig?.exec?.(cleanQuery.substring(prefix.length));
                },
                subStates: {
                    "download": {
                        prefix: "",
                        exec: query => {
                            NoonUtils.inlineTimer(() => {
                                Globals.main.beam.payload = query;
                                Globals.main.beam.reason = "dlp";
                                Globals.main.beam.show = true;
                            }, 500);
                        }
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

    readonly property var oldContent: ({
            "commands": {
                prefix: ";",
                description: "Execute Bash Commands",
                icon: "keyboard_return",
                placeholder: "Command Master ..",
                showHint: true,
                hinter: () => {
                    if (Mem.store.misc.systemCommands.length < 1)
                        NoonUtils.fetchCommands();
                    const q = cleanQuery.toLowerCase();
                    for (const cmd of Mem.store.misc.systemCommands) {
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
                placeholder: "Just Order ..?",
                showHint: true,
                hinter: () => {
                    const q = cleanQuery.toLowerCase();
                    for (const cmd of Ipc.commands) {
                        if (cmd.toLowerCase().startsWith(q))
                            return cmd;
                    }
                    return "";
                },
                executor: () => Ipc.call(Ipc.split(cleanQuery))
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

    readonly property var contentMap: ({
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
        })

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

    function getShape(shapeComp) {
        const all = shapeComp.shapes
        return all[Math.max(0, registryKeys.indexOf(activeState)) % all.length];
    }

    function getHint() {
        if (!config?.showHint) {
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

    function getDefaultBeamOptions() {
        const currentBeam = Mem.options.beam.appearance?.theme ?? "primary";
        return availableDefaultThemes[currentBeam] ?? availableDefaultThemes.primary;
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
