import qs.common.utils

JsonAdapter {
    property JO misc: JO {
        property list<string> systemCommands: []
        property list<string> keyboardLayouts: []
    }

    property JO services: JO {
        property JO search: JO {
            property list<string> history: []
        }
        property JO weather: JO {
            property var data: ({})
        }
        property JO colors: JO {
            property list<var> palettes: []
        }
        property JO icons: JO {
            property list<var> availableIconThemes: []
            property list<var> availableCursorThemes: []
        }
        property JO sounds: JO {
            property list<var> availableSounds: []
        }
        property JO ambientSounds: JO {
            property list<var> availableSounds: []
        }
    }
}
