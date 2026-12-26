pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Noon.Utils

import qs.data
import qs.common.utils
import qs.common.functions

Singleton {
    id: root

    readonly property bool ready: optionsView.loaded && statesView.loaded && wmView.loaded
    readonly property var states: statesView.data
    readonly property var options: optionsView.data
    readonly property var store: storeView.data
    readonly property var colors: colorsView.data
    readonly property var wm: wmView.data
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


    readonly property ConfigFileView colorsView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "colors"
        ColorsSchema {}
    }

    readonly property ConfigFileView wmView: ConfigFileView {
        state: false
        parentDir: "user/"
        fileName: "wm"
        WmSchema {}
    }
}
