import qs.common
import qs.common.utils

JsonAdapter {
    property string directory: Paths.methods.trim(Paths.standard.music)
    property list<string> folders: []

    property JO options: JO {
        property bool persistentMode: true
        property bool adaptiveTheme: true
        property bool showLyrics: true

        property string visualizerMode: "Filled"
        property string homePageStyle: "Seamless"
        property list<string> excludedPlayers: ["playerctld", "kdeconnectd"]
    }
}
