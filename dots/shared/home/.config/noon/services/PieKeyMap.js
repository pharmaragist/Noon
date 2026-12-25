.pragma library

// Linux input-event-codes.h (evdev) keycode map for ydotool
const KEY_MAP = {
    "esc": 1, "escape": 1,
    "1": 2, "2": 3, "3": 4, "4": 5, "5": 6, "6": 7, "7": 8, "8": 9, "9": 10, "0": 11,
    "minus": 12, "-": 12, "equal": 13, "=": 13, "backspace": 14, "tab": 15,
    "q": 16, "w": 17, "e": 18, "r": 19, "t": 20, "y": 21, "u": 22, "i": 23, "o": 24, "p": 25,
    "[": 26, "]": 27, "enter": 28, "return": 28,
    "ctrl": 29, "control": 29, "lctrl": 29,
    "a": 30, "s": 31, "d": 32, "f": 33, "g": 34, "h": 35, "j": 36, "k": 37, "l": 38,
    ";": 39, "'": 40, "`": 41,
    "shift": 42, "lshift": 42, "\\": 43,
    "z": 44, "x": 45, "c": 46, "v": 47, "b": 48, "n": 49, "m": 50,
    ",": 51, ".": 52, "/": 53, "rshift": 54,
    "alt": 56, "lalt": 56, "space": 57, "capslock": 58,
    "f1": 59, "f2": 60, "f3": 61, "f4": 62, "f5": 63, "f6": 64,
    "f7": 65, "f8": 66, "f9": 67, "f10": 68, "f11": 87, "f12": 88,
    "rctrl": 97, "ralt": 100,
    "home": 102, "up": 103, "pageup": 104, "left": 105, "right": 106,
    "end": 107, "down": 108, "pagedown": 109, "insert": 110, "delete": 111, "del": 111,
    "super": 125, "meta": 125, "win": 125, "lsuper": 125, "rsuper": 126
};

function comboToArgs(combo) {
    if (!combo || typeof combo !== "string")
        return [];
    const codes = [];
    const parts = combo.split("+");
    for (let i = 0; i < parts.length; ++i) {
        const p = parts[i].trim().toLowerCase();
        if (!p)
            continue;
        if (/^\d+$/.test(p))
            codes.push(parseInt(p, 10));
        else if (KEY_MAP[p] !== undefined)
            codes.push(KEY_MAP[p]);
    }
    if (codes.length === 0)
        return [];
    const args = [];
    for (let i = 0; i < codes.length; ++i)
        args.push(codes[i] + ":1");
    for (let i = codes.length - 1; i >= 0; --i)
        args.push(codes[i] + ":0");
    return args;
}
