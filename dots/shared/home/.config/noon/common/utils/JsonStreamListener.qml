import Quickshell.Io

Process {
    id: root
    property var data: null
    property bool mute: false
    stdinEnabled: true
    stdout: SplitParser {
        onRead: line => {
            try {
                root.data = JSON.parse(line);
            } catch (e) {
                if (!root.mute)
                    console.warn("Streamer: JSON parse failed, command:", JSON.stringify(root.command), e);
            }
        }
    }
}
