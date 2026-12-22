.pragma library

const APPS = {
    appCode: /\b(code|zed|neovim|nvim|vim|kitty|alacritty|foot|wezterm|ghostty|jetbrains|vscode|cursor|sublime|terminal)\b/,
    appBrowser: /\b(firefox|chromium|chrome|brave|zen|librewolf|vivaldi|browser|epiphany)\b/,
    appMedia: /\b(mpv|vlc|youtube|netflix|spotify|stremio|celluloid|plex)\b/,
    appChat: /\b(discord|telegram|slack|element|signal|whatsapp|vesktop)\b/,
    appGame: /\b(steam|lutris|heroic|minecraft|retroarch|gamescope|wine|proton)\b/
};

function pickFrom(list, last) {
    const pool = list.filter(x => x !== last);
    return (pool.length ? pool : list)[Math.floor(Math.random() * (pool.length || list.length))] || "";
}

function categoryForApp(appId, title) {
    const s = ((appId || "") + " " + (title || "")).toLowerCase().replace(/_/g, " ");
    return Object.keys(APPS).find(k => APPS[k].test(s)) || "";
}
