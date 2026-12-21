import qs.common
import qs.common.utils

JsonAdapter {
    id: root
    property list<string> pkgsToCheck: ["linux", "zed"]
    property var list: [
        {
            "name": "image",
            "icon": "image",
            "type": "fetch",
            "description": "Wallpaper and images depth manipulations as u2net",
            "mirrors": {
                "https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2net.onnx": "~/.u2net/u2net.onnx",
                "https://github.com/microsoft/onnxruntime/releases/download/v1.24.4/onnxruntime-linux-x64-1.24.4.tgz": "~/.u2net/libonnxruntime.so.1.24.4"
            }
        },
        {
            "name": "stt-en",
            "icon": "mic",
            "type": "fetch",
            "description": "Whisper small.en (q5_1, ~190 MB) English speech-to-text model",
            "mirrors": {
                "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.en-q5_1.bin": "~/.local/share/noon/models/ggml-small.en-q5_1.bin"
            }
        },
        {
            "name": "stt-ar",
            "icon": "mic",
            "type": "fetch",
            "description": "Whisper large-v3-turbo Arabic (q8_0, ~874 MB) speech-to-text model",
            "mirrors": {
                "https://huggingface.co/JoaoZaokk/whisper-large-v3-turbo-arabic-dialectal-v2-ggml/resolve/main/ggml-whisper-large-v3-turbo-arabic-dialectal-v2-q8_0.bin": "~/.local/share/noon/models/ggml-whisper-large-v3-turbo-arabic-dialectal-v2-q8_0.bin"
            }
        }
    ]
}
