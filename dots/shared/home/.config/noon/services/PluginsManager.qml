pragma Singleton
import QtQuick
import Noon.Utils
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils
import qs.common.functions
import qs.services
import qs.data

Singleton {
    id: root

    property string selectedLocation: ""
    readonly property bool developmentMode: true
    readonly property bool enablePlugins: true
    readonly property list<string> plugins: allPlugins.map(plugin => plugin.group)
    readonly property list<string> cmd: [Paths.scripts.pluginsHelper]
    // available from the Noon-Plugins GitHub index
    property var hubPlugins: []

    function refreshHub() {
        StoreService.refresh(list => {
            root.hubPlugins = list || [];
        });
    }

    function installFromHub(id) {
        const hit = hubPlugins.find(p => p && (p.id === id || p.name === id));
        if (!hit)
            return;
        StoreService.install(hit, (res, err) => {
            if (!err)
                refreshAll();
        });
    }

    readonly property alias sidebarPlugins: sidebar?.plugins
    readonly property alias beamPlugins: beam?.plugins
    readonly property alias desktopWidgetsPlugins: desktopWidgets?.plugins

    readonly property var allPlugins: [
        {
            group: "sidebar",
            data: PluginsManager.sidebarPlugins
        },
        {
            group: "beam",
            data: PluginsManager.beamPlugins
        },
        {
            group: "widgets",
            data: PluginsManager.desktopWidgetsPlugins
        }
    ]

    PluginExtractor {
        id: beam
        group: "beam"
    }

    PluginExtractor {
        id: sidebar
        group: "sidebar"
        onPluginsChanged: SidebarData.rebuildAll()
    }

    PluginExtractor {
        id: desktopWidgets
        group: "widgets"
    }

    function _openPicker(afterPick) {
        DBusService.pickFiles({
            title: "Select Plugin Dir",
            multiple: false,
            filters: [
                ["Plugin archives", [[0, "*.zip"], [0, "*.tar.gz"], [0, "*.tar"]]],
                ["All files", [[0, "*"]]]
            ]
        }, uris => {
            root.selectedLocation = Paths.methods.trim(uris[0]);
            Ipc.call(["sidebar", "reveal", "Plugins"]);
            afterPick?.();
        });
    }

    function select() {
        _openPicker(null);
    }

    function selectAndInstall() {
        _openPicker(() => install());
    }

    function disable(group, name) {
        actionProc.command = [...root.cmd, "disable", group, name];
        actionProc.running = true;
    }
    function enable(group, name) {
        actionProc.command = [...root.cmd, "enable", group, name];
        actionProc.running = true;
    }
    function install(zip = root.selectedLocation) {
        actionProc.command = [...root.cmd, "install", zip];
        actionProc.running = true;
    }
    function remove(group, name) {
        actionProc.command = [...root.cmd, "remove", group, name];
        actionProc.running = true;
    }

    function action(plugin, action) {
        if (!plugin)
            return;
        actionProc.command = [...root.cmd, action, plugin];
        actionProc.running = true;
    }

    QmlCrawler {
        enabled: root.developmentMode
        folder: Qt.resolvedUrl(Paths.plugins.main)
        onContentsChanged: Quickshell.reload(true)
    }

    function refreshAll() {
        sidebar.refresh();
        beam.refresh();
    }

    Component.onCompleted: refreshHub()

    Process {
        id: actionProc
        onStarted: console.log(command.join())
        onExited: refreshAll()
    }

    NpcHandler {
        target: "plugins"
        function reload(): void {
            root.refreshAll();
        }
    }
}
