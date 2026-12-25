import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Widgets
import qs.common
import qs.common.functions
import qs.common.utils
import qs.common.widgets
import qs.services

IconImage {
    id: root

    property string url
    property string displayText
    property real size: 32
    property string downloadUserAgent: Mem.options.networking.userAgent ?? ""
    property string faviconDownloadPath: Paths.services.favicons
    property string domainName: {
        if (!url || (!url.startsWith("http://") && !url.startsWith("https://")))
            return "";
        return url.includes("vertexaisearch") ? displayText : TextUtils.getDomain(url);
    }
    property string faviconUrl: domainName ? `https://www.google.com/s2/favicons?domain=${encodeURIComponent(domainName)}&sz=32` : ""
    property string fileName: domainName ? `${domainName}.png` : ""
    property string faviconFilePath: fileName ? `${faviconDownloadPath}/${fileName}` : ""
    property string urlToLoad
    property string _lastRequestedPath: ""

    function loadFavicon() {
        if (!root.domainName || !root.faviconFilePath) {
            root.urlToLoad = "";
            return;
        }
        if (root._lastRequestedPath === root.faviconFilePath && (faviconDownloadProcess.running || root.urlToLoad === root.faviconFilePath))
            return;
        root._lastRequestedPath = root.faviconFilePath;
        root.urlToLoad = "";
        faviconDownloadProcess.running = false;
        faviconDownloadProcess.command = [
            "bash",
            "-c",
            `mkdir -p "$1" && { [ -s "$2" ] || { curl -sfL -H "User-Agent: $4" "$3" -o "$2.tmp" && mv -f "$2.tmp" "$2"; }; }`,
            "--",
            root.faviconDownloadPath,
            root.faviconFilePath,
            root.faviconUrl,
            root.downloadUserAgent
        ];
        faviconDownloadProcess.running = true;
    }

    onFaviconFilePathChanged: loadFavicon()
    Component.onCompleted: loadFavicon()

    source: root.urlToLoad ? `file://${root.urlToLoad}` : ""
    implicitSize: root.size
    layer.enabled: true

    Process {
        id: faviconDownloadProcess

        running: false
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.urlToLoad = root.faviconFilePath;
            } else if (exitCode !== 15) {
                console.warn("Favicon: curl failed with exit code", exitCode, "for", root.faviconUrl);
            }
        }
    }

    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.implicitSize
            height: root.implicitSize
            radius: Rounding.full
        }
    }
}
