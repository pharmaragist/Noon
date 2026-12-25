pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Noon.Utils
import qs.common.utils
import qs.common.functions
import qs.data

Singleton {
    id: root

    readonly property bool ready: optionsView.loaded && statesView.loaded && wmView.loaded
    readonly property var states: statesView.data
    readonly property var options: optionsView.data
    readonly property var store: storeView.data
    readonly property var looks: looksView.data
    readonly property var ai: aiView.data
    readonly property var todo: todoView.data
    readonly property var timers: timersView.data
    readonly property var colors: colorsView.data
    readonly property var beats: beatsView.data
    readonly property var pkgs: pkgsView.data
    readonly property var wm: wmView.data
    readonly property var buddy: buddyView.data
    readonly property var pie: pieView.data
    readonly property var env: envView.data


    readonly property EnvManager envView: EnvManager {
        path: Paths.standard.home + "/.env"
    }

    readonly property ConfigFileView optionsView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "options"
        OptionsSchema {}
    }

    readonly property ConfigFileView statesView: ConfigFileView {
        fileName: "states"
        StatesSchema {}
    }

    readonly property ConfigFileView storeView: ConfigFileView {
        watchChanges: false
        fileName: "store"
        StoreSchema {}
    }

    readonly property ConfigFileView aiView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "ai"
        HarnessSchema {}
    }

    readonly property ConfigFileView todoView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "todo"
        TodoSchema {}
    }

    readonly property ConfigFileView timersView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "timers"
        TimersSchema {}
    }

    readonly property ConfigFileView beatsView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "beats"
        BeatsSchema {}
    }

    readonly property ConfigFileView colorsView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "colors"
        ColorsSchema {}
    }

    readonly property ConfigFileView looksView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "looks"
        LooksSchema {}
    }

    readonly property ConfigFileView pkgsView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "pkgs"
        PackagesSchema {}
    }

    readonly property ConfigFileView wmView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "wm"
        WmSchema {}
    }

    readonly property ConfigFileView buddyView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "buddy"
        BuddySchema {}
    }

    readonly property ConfigFileView pieView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "pie"
        PieSchema {}
    }
}
