import qs.common
import qs.common.utils

JsonAdapter {
    property string directory: Paths.methods.trim(Paths.standard.music)
    property list<string> folders: []

    property JO options: JO {
        property int fetchLimit: 72

        property bool persistentMode: true
        property bool adaptiveTheme: true
        property bool showLyrics: true

        property string visualizerMode: "Filled"
        property string homePageStyle: "PixelPlayer"
        property list<string> excludedPlayers: ["playerctld", "kdeconnectd"]
    }

    property JO hits: JO {
        property var searchResults: []
        property var feed: []
        property string recommendationsMode: "tracks"
    }
}
