pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick

Singleton {
    id: root

    enum Type {
        All,
        Audio,
        Picture,
        Video,
        Executable,
        Document,
        Archive,
        Code
    }

    readonly property var all: ["*"]
    readonly property var audio: ["*.mp3", "*.flac", "*.ogg", "*.wav", "*.m4a", "*.aac", "*.wma", "*.opus"]
    readonly property var picture: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.svg"]
    readonly property var video: ["*.mp4", "*.mov", "*.m4v", "*.avi", "*.mkv", "*.webm"]
    readonly property var executable: ["*.exe", "*.sh"]
    readonly property var document: ["*.txt", "*.md", "*.log", "*.json", "*.xml", "*.yaml", "*.yml", "*.ini", "*.conf", "*.cfg", "*.pdf", "*.doc", "*.docx", "*.rtf", "*.odt", "*.xls", "*.xlsx", "*.ppt", "*.pptx", "*.csv"]
    readonly property var archive: ["*.zip", "*.tar", "*.gz", "*.bz2", "*.xz", "*.7z", "*.rar", "*.tar.gz", "*.tar.bz2", "*.tar.xz"]
    readonly property var code: ["*.json", "*.qml"]

    readonly property var filters: ({
        [NameFilters.Type.All]: root.all,
        [NameFilters.Type.Audio]: root.audio,
        [NameFilters.Type.Picture]: root.picture,
        [NameFilters.Type.Video]: root.video,
        [NameFilters.Type.Executable]: root.executable,
        [NameFilters.Type.Document]: root.document,
        [NameFilters.Type.Archive]: root.archive,
        [NameFilters.Type.Code]: root.code
    })

    function matches(filePath: string, type: int): bool {
        if (type === NameFilters.Type.All)
            return true;
        const lower = filePath.toLowerCase();
        return (root.filters[type] ?? []).some(pattern => lower.endsWith(pattern.slice(1)));
    }
}
