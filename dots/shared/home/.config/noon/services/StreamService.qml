pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string catalogAddon: "https://v3-cinemeta.strem.io"
    property var streamAddons: []
    property var subtitleAddons: ["https://opensubtitles-v3.strem.io"]
    property bool useTestStreams: true

    property var homeFeeds: []
    property var catalogItems: []
    property var ytItems: []
    property string activeType: "movie"
    property string activeCatalogId: "top"
    property string activeGenre: ""
    property bool hasMore: true
    property bool ytHasMore: true

    property var currentMeta: null
    property var streams: []
    property var subtitles: []

    property bool loadingFeeds: false
    property bool loadingCatalog: false
    property bool loadingMeta: false
    property bool loadingStreams: false
    property bool loadingYt: false
    property string lastError: ""

    property string _ytQuery: ""
    property string _ytContinuation: ""
    property var _httpCache: ({})

    readonly property var genres: ["All", "Action", "Adventure", "Animation", "Comedy", "Crime", "Drama", "Fantasy", "Horror", "Mystery", "Romance", "Sci-Fi", "Thriller"]

    readonly property var testStreams: [
        {
            name: "HLS .m3u8 (Big Buck Bunny)",
            title: "Mux Public HLS Test Stream",
            url: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8",
            infoHash: "",
            fileIdx: -1,
            headers: null
        },
        {
            name: "HLS .m3u8 (Tears of Steel)",
            title: "Unified Streaming Adaptive HLS",
            url: "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8",
            infoHash: "",
            fileIdx: -1,
            headers: null
        }
    ]

    function normalizeAddonUrl(url) {
        if (!url)
            return "";
        return url.trim().replace(/\/manifest\.json$/i, "").replace(/\/+$/, "");
    }

    function getJson(url, onOk, onErr) {
        if (_httpCache[url] !== undefined) {
            Qt.callLater(() => onOk(_httpCache[url]));
            return;
        }
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status >= 200 && xhr.status < 300) {
                try {
                    const parsed = JSON.parse(xhr.responseText);
                    _httpCache[url] = parsed;
                    onOk(parsed);
                } catch (e) {
                    if (onErr)
                        onErr("Invalid JSON from " + url);
                }
            } else {
                if (onErr)
                    onErr("HTTP " + xhr.status + " from " + url);
            }
        };
        xhr.send();
    }

    function parseYtItems(items) {
        const out = [];
        let nextToken = "";

        for (let i = 0; i < items.length; i++) {
            const entry = items[i];
            if (entry.itemSectionRenderer) {
                const sub = entry.itemSectionRenderer.contents || [];
                for (let j = 0; j < sub.length; j++) {
                    const v = sub[j].videoRenderer;
                    if (!v || !v.videoId)
                        continue;
                    const title = (v.title?.runs ?? []).map(r => r.text).join("") || "Untitled";
                    const channel = (v.ownerText?.runs ?? []).map(r => r.text).join("");
                    const durText = v.lengthText?.simpleText ?? "";
                    out.push({
                        id: v.videoId,
                        type: "yt",
                        name: title,
                        channel: channel,
                        durationText: durText,
                        poster: `https://i.ytimg.com/vi/${v.videoId}/hqdefault.jpg`,
                        url: `https://www.youtube.com/watch?v=${v.videoId}`
                    });
                }
            } else if (entry.continuationItemRenderer) {
                nextToken = entry.continuationItemRenderer?.continuationEndpoint?.continuationCommand?.token ?? "";
            }
        }
        return {
            items: out,
            token: nextToken
        };
    }

    function searchYt(query, append = false) {
        const q = (query ?? "").trim();
        if (!q || (append && (loadingYt || !_ytContinuation)))
            return;

        if (!append) {
            _ytQuery = q;
            _ytContinuation = "";
            ytHasMore = true;
            ytItems = [];
        }

        loadingYt = true;
        lastError = "";

        const body = {
            context: {
                client: {
                    clientName: "WEB",
                    clientVersion: "2.20240101.00.00"
                }
            }
        };
        if (append)
            body.continuation = _ytContinuation;
        else
            body.query = q;

        const xhr = new XMLHttpRequest();
        xhr.open("POST", "https://www.youtube.com/youtubei/v1/search?prettyPrint=false");
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            loadingYt = false;
            if (xhr.status >= 200 && xhr.status < 300) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    const sections = append ? (data?.onResponseReceivedCommands?.[0]?.appendContinuationItemsAction?.continuationItems ?? []) : (data?.contents?.twoColumnSearchResultsRenderer?.primaryContents?.sectionListRenderer?.contents ?? []);

                    const parsed = parseYtItems(sections);
                    _ytContinuation = parsed.token;
                    ytHasMore = parsed.token.length > 0;
                    ytItems = append ? ytItems.concat(parsed.items) : parsed.items;
                } catch (e) {
                    lastError = "YouTube parse error";
                }
            } else {
                lastError = "YouTube HTTP " + xhr.status;
            }
        };
        xhr.send(JSON.stringify(body));
    }

    function loadMoreYt() {
        if (_ytQuery && !loadingYt && ytHasMore && _ytContinuation)
            searchYt(_ytQuery, true);
    }

    function buildCatalogUrl(type, catalogId, genre, skip) {
        const base = normalizeAddonUrl(catalogAddon);
        const extra = [];
        if (genre && genre !== "All")
            extra.push(`genre=${encodeURIComponent(genre)}`);
        if (skip > 0)
            extra.push(`skip=${skip}`);

        return extra.length > 0 ? `${base}/catalog/${type}/${catalogId}/${extra.join("&")}.json` : `${base}/catalog/${type}/${catalogId}.json`;
    }

    function loadHomeFeeds() {
        const base = normalizeAddonUrl(catalogAddon);
        if (!base)
            return;

        const defs = [
            {
                title: "Popular Movies",
                type: "movie",
                catalogId: "top"
            },
            {
                title: "Top Rated Movies",
                type: "movie",
                catalogId: "imdbRating"
            },
            {
                title: "Popular Series",
                type: "series",
                catalogId: "top"
            },
            {
                title: "Top Rated Series",
                type: "series",
                catalogId: "imdbRating"
            }
        ];

        loadingFeeds = true;
        lastError = "";
        let pending = defs.length;
        const results = new Array(defs.length);

        defs.forEach((def, idx) => {
            getJson(buildCatalogUrl(def.type, def.catalogId, "", 0), data => {
                results[idx] = {
                    title: def.title,
                    type: def.type,
                    catalogId: def.catalogId,
                    items: data?.metas ?? []
                };
                if (idx === 0 && catalogItems.length === 0)
                    catalogItems = results[idx].items;
                pending--;
                if (pending <= 0) {
                    homeFeeds = results.filter(Boolean);
                    loadingFeeds = false;
                }
            }, err => {
                lastError = err;
                pending--;
                if (pending <= 0) {
                    homeFeeds = results.filter(Boolean);
                    loadingFeeds = false;
                }
            });
        });
    }

    function loadCatalog(type = "movie", catalogId = "top", genre = "", append = false) {
        const base = normalizeAddonUrl(catalogAddon);
        if (!base)
            return;

        const skip = append ? catalogItems.length : 0;
        activeType = type;
        activeCatalogId = catalogId;
        activeGenre = genre;
        loadingCatalog = true;
        lastError = "";

        getJson(buildCatalogUrl(type, catalogId, genre, skip), data => {
            const metas = data?.metas ?? [];
            hasMore = metas.length > 0;
            catalogItems = append ? catalogItems.concat(metas) : metas;
            loadingCatalog = false;
        }, err => {
            lastError = err;
            loadingCatalog = false;
        });
    }

    function loadMore() {
        if (!loadingCatalog && hasMore)
            loadCatalog(activeType, activeCatalogId, activeGenre, true);
    }

    function search(query, type = "all") {
        const q = (query ?? "").trim();
        if (!q) {
            loadCatalog(activeType, activeCatalogId, activeGenre, false);
            return;
        }

        const base = normalizeAddonUrl(catalogAddon);
        const encoded = encodeURIComponent(q);
        loadingCatalog = true;
        hasMore = false;
        lastError = "";

        if (type !== "all") {
            getJson(`${base}/catalog/${type}/top/search=${encoded}.json`, data => {
                catalogItems = data?.metas ?? [];
                loadingCatalog = false;
            }, err => {
                lastError = err;
                loadingCatalog = false;
            });
            return;
        }

        let pending = 2;
        let combined = [];
        const finish = () => {
            pending--;
            if (pending <= 0) {
                catalogItems = combined;
                loadingCatalog = false;
            }
        };

        for (const t of ["movie", "series"]) {
            getJson(`${base}/catalog/${t}/top/search=${encoded}.json`, data => {
                combined = combined.concat(data?.metas ?? []);
                finish();
            }, err => {
                lastError = err;
                finish();
            });
        }
    }

    function loadMeta(type, id) {
        const base = normalizeAddonUrl(catalogAddon);
        if (!base || !type || !id)
            return;

        loadingMeta = true;
        currentMeta = null;
        streams = [];
        subtitles = [];
        lastError = "";

        getJson(`${base}/meta/${type}/${encodeURIComponent(id)}.json`, data => {
            currentMeta = data?.meta ?? null;
            loadingMeta = false;
        }, err => {
            lastError = err;
            loadingMeta = false;
        });
    }

    function loadStreams(type, id) {
        const addons = (streamAddons || []).map(normalizeAddonUrl).filter(Boolean);
        streams = [];
        if (addons.length === 0) {
            if (useTestStreams)
                streams = testStreams;
            return;
        }
        if (!type || !id)
            return;

        loadingStreams = true;
        lastError = "";
        let pending = addons.length;
        let collected = [];

        const finish = () => {
            pending--;
            if (pending <= 0) {
                streams = collected.length > 0 ? collected : (useTestStreams ? testStreams : []);
                loadingStreams = false;
            }
        };

        for (const base of addons) {
            getJson(`${base}/stream/${type}/${encodeURIComponent(id)}.json`, data => {
                const list = (data?.streams ?? []).map(s => ({
                            name: s.name || s.addon || "Stream",
                            title: s.title || s.description || "",
                            url: s.url || "",
                            infoHash: s.infoHash || "",
                            fileIdx: s.fileIdx ?? -1,
                            headers: s.behaviorHints?.proxyHeaders?.request ?? null
                        }));
                collected = collected.concat(list);
                finish();
            }, () => finish());
        }
    }

    function loadSubtitles(type, id) {
        const addons = (subtitleAddons || []).map(normalizeAddonUrl).filter(Boolean);
        subtitles = [];
        if (addons.length === 0 || !type || !id)
            return;

        let pending = addons.length;
        let collected = [];

        const finish = () => {
            pending--;
            if (pending <= 0)
                subtitles = collected;
        };

        for (const base of addons) {
            getJson(`${base}/subtitles/${type}/${encodeURIComponent(id)}.json`, data => {
                collected = collected.concat(data?.subtitles ?? []);
                finish();
            }, () => finish());
        }
    }

    Component.onCompleted: loadHomeFeeds()
}
