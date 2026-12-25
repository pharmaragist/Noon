pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.common.utils
import qs.common.functions
import qs.common

Singleton {
    id: service

    property string translatedText: ""
    property list<string> languages: []
    property bool isTranslating: false

    property string targetLanguage: Mem.options.services.translator.targetLanguage ?? "en"
    property string sourceLanguage: Mem.options.services.translator.sourceLanguage ?? "auto"

    property string _currentInputText: ""
    property var _translationCallback: null
    property var _activeRequest: null
    property var _cache: ({})
    property var _langCodeMap: ({
            "auto": "auto",
            "english": "en",
            "العربية": "ar",
            "arabic": "ar"
        })

    Component.onCompleted: {
        loadLanguages();
    }

    function loadLanguages() {
        getLanguagesProc.running = true;
    }

    function _resolveCode(lang) {
        if (!lang)
            return "auto";
        const key = lang.trim().toLowerCase();
        return service._langCodeMap[key] ?? lang.trim();
    }

    function translate(text, callback) {
        if (service._activeRequest) {
            service._activeRequest.abort();
            service._activeRequest = null;
        }

        const trimmed = text ? text.trim() : "";
        if (trimmed.length === 0) {
            service._currentInputText = "";
            service.translatedText = "";
            service.isTranslating = false;
            if (callback)
                callback("");
            return;
        }

        service._currentInputText = trimmed;
        service._translationCallback = callback;

        const sl = _resolveCode(service.sourceLanguage);
        const tl = _resolveCode(service.targetLanguage);
        const cacheKey = `${sl}|${tl}|${trimmed}`;

        if (service._cache[cacheKey] !== undefined) {
            const cached = service._cache[cacheKey];
            service.translatedText = cached;
            service.isTranslating = false;
            if (callback)
                callback(cached);
            return;
        }

        service.isTranslating = true;

        const xhr = new XMLHttpRequest();
        service._activeRequest = xhr;
        const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=${encodeURIComponent(sl)}&tl=${encodeURIComponent(tl)}&dt=t&q=${encodeURIComponent(trimmed)}`;

        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || service._activeRequest !== xhr)
                return;

            service._activeRequest = null;
            service.isTranslating = false;

            let result = "";
            if (xhr.status === 200) {
                try {
                    const data = JSON.parse(xhr.responseText);
                    if (Array.isArray(data?.[0]))
                        result = data[0].map(seg => seg?.[0] ?? "").join("").trim();
                } catch (e) {
                    result = "";
                }
            }

            if (result) {
                const keys = Object.keys(service._cache);
                if (keys.length >= 200)
                    delete service._cache[keys[0]];
                service._cache[cacheKey] = result;
            }

            service.translatedText = result;
            if (callback)
                callback(result);
        };

        xhr.open("GET", url);
        xhr.send();
    }

    function setTargetLanguage(lang, retranslate) {
        service.targetLanguage = lang;
        if (retranslate && service._currentInputText.length > 0) {
            translate(service._currentInputText, service._translationCallback);
        }
    }

    function setSourceLanguage(lang, retranslate) {
        service.sourceLanguage = lang;
        if (retranslate && service._currentInputText.length > 0) {
            translate(service._currentInputText, service._translationCallback);
        }
    }

    function play(text: string) {
        NoonUtils.execDetached(["trans", "-p", text]);
    }

    Process {
        id: getLanguagesProc
        command: ["trans", "-list-all", "-no-bidi"]
        property var bufferLines: []
        running: false

        stdout: SplitParser {
            onRead: data => {
                getLanguagesProc.bufferLines.push(data);
            }
        }

        onExited: (exitCode, exitStatus) => {
            const map = {
                "auto": "auto"
            };
            const langs = [];
            for (const line of getLanguagesProc.bufferLines) {
                const parts = line.trim().split(/\s{2,}/);
                if (parts.length >= 3) {
                    const [code, english, endonym] = parts;
                    map[code.toLowerCase()] = code;
                    map[english.toLowerCase()] = code;
                    map[endonym.toLowerCase()] = code;
                    langs.push(endonym);
                }
            }
            if (langs.length > 0) {
                langs.sort((a, b) => a.localeCompare(b));
                langs.unshift("auto");
                service._langCodeMap = map;
                service.languages = langs;
            }
            getLanguagesProc.bufferLines = [];
        }
    }
}
