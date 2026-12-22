.pragma library

const TAU = Math.PI * 2;
const VECTORS = {
    neutral: [0, 0, 0, 0], happy: [1, 0.5, 0.4, 0], angry: [-1, 0.8, 1, 0], sad: [-1, -0.4, -1, 0], crying: [-1, 0.3, -1, 0],
    surprised: [0, 1, -0.3, 1], sleepy: [0, -1, -0.3, 0], curious: [0.2, 0.2, 0, 1], scared: [-0.8, 1, -1, 0.4], love: [1, 0.2, -0.4, 0],
    smug: [0.6, -0.3, 1, 0], bored: [-0.3, -0.6, 0.3, 0], excited: [1, 1, 0.5, 0.5],
    vibing: [0.8, 0.4, 0.2, 0], hum: [0.9, 0, 0, 0], wink: [0, 0, 0, 0], yawn: [0, -0.8, 0, 0], peek: [0, 0.2, 0, 0]
};
const STAGES = {
    happy: ["content", "pleased", "cheerful", "delighted", "ecstatic"], angry: ["irritated", "annoyed", "cross", "mad", "furious"],
    sad: ["down", "gloomy", "upset", "tearful", "heartbroken"], sleepy: ["relaxed", "tired", "drowsy", "dozing", "asleep"],
    surprised: ["alerted", "startled", "jolted", "amazed", "shocked"], scared: ["uneasy", "nervous", "worried", "afraid", "terrified"],
    curious: ["noticing", "interested", "inquisitive", "intrigued", "fascinated"]
};
const ALIASES = Object.keys(STAGES).reduce((all, family) => {
    STAGES[family].forEach((name, i) => all[name] = family + ":" + (i + 1) / 5);
    return all;
}, { swear: "angry", cry: "crying", alert: "surprised", oops: "surprised", kiss: "love", listen: "surprised:0.6", sleep: "sleepy", think: "curious:0.8" });
const RATES = [90, 200, 60, 140];
const ACTS = ["vibing", "hum", "wink", "yawn", "peek"];
const LOOKS = ["happy", "angry", "sad", "crying", "surprised", "sleepy", "curious"];
const EFFECTS = {
    joy: [0.45, -0.65, 1, 0, 0], rage: [0.15, -0.3, -0.2, 1, -0.4], grief: [0, -0.2, 0.3, -1, 0.25], sob: [0.25, -0.4, 0.4, 0, -0.3],
    up: [0, 0.2, 0, 0, -0.1], calm: [0.35, -0.75, -0.7, -0.1, -0.2], novel: [0.1, 0.05, 0, 0, -0.35]
};
const SHAPES = {
    capsule: () => ({ fill: box(14, 28, 7) }),
    cube: () => ({ fill: box(26, 22, 7) }),
    ring: () => ({ line: oval(0, 0, 10, 12), width: 5 }),
    orb: () => ({ fill: oval(0, 0, 14, 15), hole: oval(-4, -5, 4, 4) }),
    anime: () => ({ fill: oval(0, 0, 12, 17), hole: oval(-3, -7, 4.5, 5) + oval(4, 7, 2, 2) }),
    sparkle: () => ({ fill: oval(0, 0, 14, 16), hole: "M5-13L7-7L13-5L7-3L5 3L3-3L-3-5L3-7Z" + oval(-5, 8, 2.5, 2.5) }),
    cat: () => ({ fill: "M-15 0Q0-22 15 0Q0 22-15 0Z", hole: oval(0, 0, 3, 9) }),
    heart: () => ({ fill: heart(0, 0, 1), hole: oval(-5, -5, 2.2, 2.2) }),
    star: () => ({ fill: poly(Array.from({ length: 10 }, (_, i) => [Math.sin(i * TAU / 10) * (i % 2 ? 7 : 15), 2 - Math.cos(i * TAU / 10) * (i % 2 ? 7 : 15)])) }),
    visor: () => ({ fill: box(30, 16, 8), hole: box(20, 3.4, 1.7) })
};
const STYLES = Object.keys(SHAPES).concat("kaomoji", "pixel");
const NAMES = Object.keys(VECTORS);
const PIXELS = {
    neutral: ["010", "111", "111", "111", "010"], happy: ["000", "010", "101", "000", "000"], angry: ["100", "110", "111", "111", "010"],
    sad: ["001", "011", "111", "111", "010"], surprised: ["111", "101", "101", "101", "111"], sleepy: ["000", "000", "000", "111", "000"],
    curious: ["010", "101", "001", "010", "010"], crying: ["111", "010", "010", "010", "010"], vibing: ["000", "010", "101", "101", "000"]
};
const TINTS = { heart: "#ff4d7a", sparkle: "#7ad7ff", anime: "#c79bff" };

const ink = (color, line, fill = "", width = 2.2, alpha = 1) => ({ color, line, fill, width, alpha });
const spark = (x, y, r) => `M${x} ${y - r}Q${x} ${y} ${x + r} ${y}Q${x} ${y} ${x} ${y + r}Q${x} ${y} ${x - r} ${y}Q${x} ${y} ${x} ${y - r}Z`;
const drop = (x, y, r) => `M${x} ${y - 2 * r}Q${x + 2.2 * r} ${y + r} ${x} ${y + r}Q${x - 2.2 * r} ${y + r} ${x} ${y - 2 * r}Z`;
const zed = (x, y, k) => `M${x} ${y}h${k}l${-k} ${k}h${k}`;

const ACCENTS = {
    wink: (o, t) => o > 0 ? [ink("#ffc53d", "", spark(20, -12, 3 + 3 * Math.sin(t * Math.PI)), 0)] : [],
    yawn: (o, t) => o > 0 ? [ink("#9fd8ff", "", drop(14, 9, 2), 0, Math.sin(t * Math.PI))] : [],
    hum: (o, t) => o > 0 ? [ink("#ff6bd6", `M23 ${-12 - t * 10}v-10q1 3 5 4`, oval(20, -12 - t * 10, 3.2, 2.4), 2, 1 - t)] : [],
    vibing: (o, t) => {
        const y = (t * 2 + (o > 0 ? 0.5 : 0)) % 1, x = o * (27 + y * 5), top = -14 - y * 14;
        const bar = k => 2 + 7 * Math.abs(Math.sin(t * TAU * 4 + k + o));
        return [
            ink("#8b7cff", `M${-o * 8}-25Q${o * 24}-27 ${o * 24}-4`, oval(o * 24, 3, 4, 8), 3),
            ink("#ff6bd6", `M${x + 3} ${top}v-10q1 3 5 4`, oval(x, top, 3.2, 2.4), 2, 1 - y),
            ink("#3ecf8e", `M-8 25v${-bar(0)}M0 25v${-bar(2)}M8 25v${-bar(4)}`, "", 3.5)
        ];
    }
};
const MOTIONS = {
    vibing: t => [Math.sin(t * TAU * 2) * 1.5, Math.abs(Math.sin(t * TAU * 2)) * 3, Math.sin(t * TAU * 2) * 9],
    yawn: t => [0, -Math.sin(t * Math.PI) * 3, 0],
    peek: t => [Math.sin(t * TAU) * 5, 0, 0],
    hum: t => [0, 0, Math.sin(t * TAU) * 6]
};

function parse(kind) {
    const [name, level] = String(kind).split(":"), [key, stage] = (ALIASES[name] || name).split(":");
    return [key, Number(level !== undefined ? level : stage !== undefined ? stage : 1)];
}

function mood(v, a, kind) {
    const [key, level] = parse(kind);
    return VECTORS[key] ? (level === 1 ? key : key + ":" + level) : "neutral";
}

function vec(kind) {
    const [key, level] = parse(kind);
    return (VECTORS[key] || VECTORS.neutral).map(x => x * level);
}

function spring(now, speed, goal, dt) {
    const next = speed.map((x, i) => {
        const k = RATES[i] * (Math.abs(goal[i]) > Math.abs(now[i]) ? 1 : 0.35);
        return x + ((goal[i] - now[i]) * k - x * 1.7 * Math.sqrt(k)) * dt;
    });
    const moved = now.map((x, i) => x + next[i] * dt);
    const done = moved.every((x, i) => Math.abs(goal[i] - x) < 0.003 && Math.abs(next[i]) < 0.02);
    return done ? [goal.slice(), [0, 0, 0, 0], true] : [moved, next, false];
}

function follow(now, goal, dt) {
    return now.map((x, i) => x + (goal[i] - x) * Math.min(1, dt * 30));
}

function label(e) {
    const cos = n => VECTORS[n].reduce((sum, x, i) => sum + x * e[i], 0) / Math.hypot(...VECTORS[n]);
    return Math.hypot(...e) < 0.2 ? "neutral" : LOOKS.reduce((a, b) => cos(b) > cos(a) ? b : a);
}

function look(kind, e) {
    return ACTS.indexOf(kind) < 0 ? label(e) : kind;
}

function drives(e) {
    const [v, a, d, n] = e, pain = Math.max(0, -v), up = Math.max(0, a), sub = Math.max(0, -d), grief = Math.sqrt(pain * sub);
    return {
        joy: Math.max(0, v), rage: Math.sqrt(pain * Math.max(0, d)), grief, up, calm: Math.max(0, -a), novel: Math.max(0, n),
        sob: Math.max(0, Math.min(1, (grief - 0.8) * 5)) * Math.min(1, (1 - up) * 2), fear: Math.cbrt(pain * sub * up), quirk: Math.max(0, n - up)
    };
}

function heat(e) {
    return Math.max(0, drives(e).rage - 0.6) * 1.5;
}

function oval(x, y, rx, ry) {
    return `M${x - rx} ${y}A${rx} ${ry} 0 1 0 ${x + rx} ${y}A${rx} ${ry} 0 1 0 ${x - rx} ${y}Z`;
}

function box(w, h, r) {
    const x = w / 2, y = h / 2, c = Math.min(r, x, y);
    return `M${c - x} ${-y}H${x - c}A${c} ${c} 0 0 1 ${x} ${c - y}V${y - c}A${c} ${c} 0 0 1 ${x - c} ${y}`
        + `H${c - x}A${c} ${c} 0 0 1 ${-x} ${y - c}V${c - y}A${c} ${c} 0 0 1 ${c - x} ${-y}Z`;
}

function heart(x, y, k) {
    const p = (a, b) => `${x + a * k} ${y + b * k}`;
    return `M${p(0, 8)}C${p(-3, 4)} ${p(-15, 1)} ${p(-15, -5)}C${p(-15, -12)} ${p(-6, -15)} ${p(0, -8)}`
        + `C${p(6, -15)} ${p(15, -12)} ${p(15, -5)}C${p(15, 1)} ${p(3, 4)} ${p(0, 8)}Z`;
}

function poly(pts, closed = true) {
    return pts.map((p, i) => `${i ? "L" : "M"}${Math.round(p[0] * 100) / 100} ${Math.round(p[1] * 100) / 100}`).join("") + (closed ? "Z" : "");
}

function kaomoji(name, s) {
    return {
        neutral: "M0-7V7", happy: "M-9 4L0-6L9 4", angry: s > 0 ? "M-7-8L6 0L-7 8" : "M7-8L-6 0L7 8", sad: "M-9-5H9M0-5V9",
        surprised: oval(0, 0, 10, 10), sleepy: "M-9 2H9", curious: s > 0 ? "M-7-7A10 10 0 1 1 0 3V5M0 11V11.1" : "M0-3V4",
        crying: "M-9-6H9M-4-6V9M4-6V9", vibing: "M-9 3Q0-10 9 3"
    }[name];
}

function art(style, name, side) {
    const s = -side;
    name = name === "wink" ? (side > 0 ? "sleepy" : "neutral") : { yawn: "sleepy", peek: "neutral", hum: "happy" }[name] || name;
    if (style === "kaomoji")
        return { fill: "", hole: "", line: kaomoji(name, s), width: name === "neutral" ? 7 : 4 };
    if (style === "pixel")
        return { line: "", hole: "", width: 0, fill: PIXELS[name].map((row, y) => [...row].map((on, x) =>
            on === "1" ? `M${(s < 0 ? 2 - x : x) * 7 - 10} ${y * 7 - 17}h6v6h-6Z` : "").join("")).join("") };
    return Object.assign({ fill: "", line: "", width: 0, hole: "" }, (SHAPES[style] || SHAPES.capsule)());
}

function face(e, kind, side) {
    if (kind === "wink" && side > 0)
        return [1.4, 0.2, 0.9, 0, 1];
    const f = drives(e);
    const p = Object.keys(EFFECTS).reduce((sum, k) => sum.map((x, i) => x + f[k] * EFFECTS[k][i]), [1, 1, 0, 0, 1]);
    p[1] = Math.max(0.2, p[1] * (1 + f.quirk * (side < 0 ? 0.22 : -0.4)));
    p[3] += f.quirk * (side < 0 ? -0.3 : 0.3);
    return p;
}

function arc(x1, y1, rx, ry, large, sweep, x2, y2) {
    let dx = (x1 - x2) / 2 / rx, dy = (y1 - y2) / 2 / ry, q = dx * dx + dy * dy;
    if (q > 1) {
        const k = Math.sqrt(q);
        rx *= k, ry *= k, dx /= k, dy /= k, q = 1;
    }
    const f = (large !== sweep ? 1 : -1) * Math.sqrt(Math.max(0, 1 / q - 1)), cx = f * dy, cy = -f * dx;
    const a = Math.atan2(dy - cy, dx - cx);
    let da = Math.atan2(-dy - cy, -dx - cx) - a;
    da += sweep && da < 0 ? TAU : !sweep && da > 0 ? -TAU : 0;
    return u => [(x1 + x2) / 2 + rx * (cx + Math.cos(a + da * u)), (y1 + y2) / 2 + ry * (cy + Math.sin(a + da * u))];
}

function bezier(p) {
    return u => {
        let q = p;
        while (q.length > 1)
            q = q.slice(1).map((b, k) => [q[k][0] + (b[0] - q[k][0]) * u, q[k][1] + (b[1] - q[k][1]) * u]);
        return q[0];
    };
}

function flat(d) {
    const t = d.match(/[a-z]|-?(\d*\.)?\d+(e-?\d+)?/gi) || [], subs = [];
    let i = 0, x = 0, y = 0, sub;
    const num = () => +t[i++];
    const pair = () => [num(), num()];
    const add = (f, end) => {
        const steps = Math.ceil(Math.hypot(end[0] - x, end[1] - y) / 1.5) + 1;
        for (let k = 1; k <= steps; k++)
            sub.pts.push(f(k / steps));
        [x, y] = end;
    };
    const line = end => add(bezier([[x, y], end]), end);
    while (i < t.length) {
        const c = t[i++];
        if (c === "M") {
            [x, y] = pair();
            sub = { pts: [[x, y]], closed: false };
            subs.push(sub);
        } else if (c === "L") line(pair());
        else if (c === "H") line([num(), y]);
        else if (c === "V") line([x, num()]);
        else if (c === "Q" || c === "C") {
            const p = [[x, y], pair(), pair()];
            if (c === "C") p.push(pair());
            add(bezier(p), p[p.length - 1]);
        } else if (c === "A") {
            const rx = num(), ry = num(), rot = num(), large = num(), sweep = num(), end = pair();
            add(arc(x, y, rx, ry, large, sweep, end[0], end[1]), end);
        } else if (c === "Z") {
            line(sub.pts[0]);
            sub.closed = true;
        }
    }
    return subs;
}

function base(style, name, side) {
    const rigid = style === "kaomoji" || style === "pixel";
    const e = art(style, rigid ? name : "neutral", side);
    if (rigid)
        return e;
    const f = flat(e.fill), l = flat(e.line);
    const r = f.concat(l).reduce((m, s) => s.pts.reduce((k, p) => Math.max(k, Math.abs(p[0])), m), 1);
    return { f, l, h: flat(e.hole), r, width: e.width };
}

function warp(b, pose, side) {
    if (!b.f)
        return b;
    const [w, open, bend, slant, pupil] = pose, s = -side;
    const at = p => {
        const u = p[0] / b.r, top = Math.max(0, Math.min(1, 0.5 - p[1] / 30));
        return [p[0] * w, p[1] * open + bend * 9 * (u * u - 0.5) + slant * s * u * 10 * top];
    };
    const path = subs => subs.map(c => poly(c.pts.map(at), c.closed)).join("");
    const hole = b.h.map(c => {
        const m = [0, 1].map(k => c.pts.reduce((sum, p) => sum + p[k], 0) / c.pts.length);
        return poly(c.pts.map(p => at([m[0] + (p[0] - m[0]) * pupil, m[1] + (p[1] - m[1]) * pupil])), c.closed);
    }).join("");
    return { fill: path(b.f), line: path(b.l), width: b.width, hole };
}

function eye(style, kind, side) {
    const e = vec(kind);
    return warp(base(style, look(kind, e), side), face(e, kind, side), side);
}

function accent(style, kind, e, o, t) {
    if (ACCENTS[kind])
        return ACCENTS[kind](o, t);
    const f = drives(e), y = t * 2 % 1, y3 = t * 3 % 1, w = Math.sin(t * TAU * 6), out = [];
    const ramp = (x, from) => Math.max(0, Math.min(1, (x - from) / 0.15));
    const add = (weight, color, line, fill = "", width = 2.2, alpha = 1) => weight * alpha > 0.01 && out.push(ink(color, line, fill, width, weight * alpha));
    const joy = f.joy, shock = Math.min(f.novel, f.up), dry = (1 - ramp(f.fear, 0.3)) * (1 - ramp(f.sob, 0.3)), calm = f.calm * (1 - f.grief);

    add(ramp(joy, 0.25), "#ff6b81", `M${o * 6 - 5} 14l-3 4M${o * 6 + 2} 14l-3 4M${o * 6 + 9} 14l-3 4`, "", 1.5 + joy, joy);
    const stars = spark(o * 22, -14, joy * (4 + 2 * Math.sin(t * TAU * 2))) + (joy > 0.75 ? spark(o * 11, -22, 3 + 2 * Math.cos(t * TAU * 2)) : "")
        + (joy > 0.95 ? spark(o * 26, 2, 3 + 2 * w) : "");
    if (style === "cat")
        add(ramp(joy, 0.45), "#ff9bb0", `M${o * 23} 0l${o * 8}-3M${o * 23} 5h${o * 9}M${o * 23} 10l${o * 8} 3`, "", 1.6);
    else if (style === "heart" || kind.indexOf("love") === 0)
        add(ramp(joy, 0.45), TINTS.heart, "", heart(o * 22, -8 - y * 14, 0.3 * joy), 0, 1 - y);
    else
        add(ramp(joy, 0.45), TINTS[style] || "#ffc53d", "", stars, 0);

    const vein = x => `M${x - 4}-21q4 4-2 6M${x + 2}-21q-3 5 3 6M${x - 6}-12q6 0 4 5M${x + 5}-12q-6 0-4 5`;
    add(ramp(f.rage, 0.1) * (1 - ramp(f.rage, 0.7)), "#ff8a3d", `M${-o * 8} ${-18 + f.rage * 5}L${o * 10} ${-20 - f.rage * 3}`);
    add(ramp(f.rage, 0.5) * (o > 0 ? 1 : 0), "#ff4d4d", vein(13), "", 2.2 + 0.7 * Math.abs(w));
    add(ramp(f.rage, 0.85) * (o < 0 ? 1 : 0), "#ff4d4d", vein(-13), "", 2 + 0.5 * Math.abs(w));
    add(ramp(f.rage, 0.7), "#b8b8c4", `M${o * 21} ${-4 - y3 * 10}q${o * 7}-1 ${o * 6}-7M${o * 23} ${4 - y3 * 10}q${o * 7} 1 ${o * 8}-5`, "", 2.5, 1 - y3);

    add(ramp(f.grief, 0.1) * dry, "#8fa3c4", `M-8 ${-23 + y * 3}v4M0 ${-26 + y * 3}v6M8 ${-23 + y * 3}v4`, "", 2, f.grief);
    add(ramp(f.grief, 0.45) * dry, "#8fd0ff", "", oval(0, 14 - f.grief * 6 + w * 0.4, 4 + f.grief * 4, 1 + f.grief * 2), 0, 0.85);
    add(ramp(f.grief, 0.7) * dry * (o < 0 ? 1 : 0), "#5ab0ff", "", drop(-7, 14 + y * 10, 2.5), 0, 1 - y * y);
    const sob = ramp(f.sob, 0.3);
    add(sob, "#5ab0ff", `M${o * 4} 9q${3 * w} 6 0 12t0 12`, "", 6, 0.75);
    add(sob, "#8fd0ff", "", drop(o * (12 + y3 * 14), 12 - Math.sin(y3 * Math.PI) * 9 + y3 * 12, 2.4) + drop(o * 4, 36, 1 + 2 * y3), 0, 1 - y3 * y3);
    add(sob, "#8fa3c4", `M${-o * 10}-23L${o * 10}-18`, "", 2.8);
    add(ramp(f.fear, 0.3), "#9fd8ff", "", drop(o * 20, -14 + y * 7, 3 * f.fear) + (f.fear > 0.7 ? drop(o * 25, -2 + y3 * 7, 2) : ""), 0, 1 - y * y);

    add(ramp(calm, 0.3) * (1 - ramp(calm, 0.75)), "#9d8cff", "M-7 15q7 4 14 0", "", 1.6, 0.7);
    add(ramp(calm, 0.5) * (o > 0 ? 1 : 0), "#9d8cff", zed(8 + y * 5, -12 - y * 6, 6) + (calm > 0.75 ? zed(18 + y * 5, -21 - y * 6, 4) : "")
        + (calm > 0.95 ? zed(26 + y * 4, -28 - y * 5, 3) : ""), "", 2, 1 - y * 0.6);
    const r = 2 + 3 * Math.sin(t * Math.PI);
    add(ramp(calm, 0.85) * (o < 0 ? 1 : 0), "#9fd8ff", oval(-8 - r, 10 + r, r, r), "", 1.6);

    add(ramp(shock, 0.3), "#ffc53d", `M${o * 16}-18l${o * 4}-4` + (shock > 0.55 ? `M${o * 21}-9l${o * 5}-1M${o * 8}-22l${o}-4` : ""));
    add(ramp(shock, 0.7) * (o > 0 ? 1 : 0), "#ff8a3d", "M27-27v9M27-12v.1" + (shock > 0.95 ? "M33-27v9M33-12v.1" : ""), "", 3.5);
    add(ramp(f.quirk, 0.3) * (o < 0 ? 1 : 0), "#3ecf8e", `M-10 ${-20 - f.quirk * 2}q10 ${-4 - f.quirk * 3} 20 0`, "", 2.8);
    add(ramp(f.quirk, 0.45) * (o > 0 ? 1 : 0), "#3ecf8e", `M14 ${-21 + Math.sin(t * TAU * 2) * 2}q1-6 7-5t1 7q-4 2-4 5m0 5v.1`, "", 2.8);
    return out;
}

function motion(kind, e, t) {
    if (MOTIONS[kind])
        return MOTIONS[kind](t);
    const f = drives(e), wave = k => Math.sin(t * TAU * k);
    return [f.rage * f.rage * wave(20) + f.fear * wave(14) * 0.6 + f.sob * wave(8) * 0.5,
        f.grief * 1.5 + f.calm * wave(1) * 2 + f.sob * Math.abs(wave(3)) - f.joy * Math.abs(wave(2)) * 2.5,
        f.quirk * wave(1) * 7];
}

function mouthState(kind) {
    const e = vec(kind), curve = Math.max(-1, Math.min(1, e[0] * 1.2));
    const gap = kind === "yawn" ? 1 : Math.min(1, drives(e).sob * 0.8 + Math.max(0, e[1] * e[3]));
    if (Math.abs(curve) < 0.25 && gap < 0.4)
        return { show: false, w: 0, h: 0, mode: "none" };
    return { show: true, w: 6 + 3 * Math.abs(curve), h: 3 + 3 * gap, mode: `${curve.toFixed(2)} ${gap.toFixed(2)}` };
}

function mouthPath(w, h, mode) {
    if (mode === "none")
        return "";
    const [c, g] = mode.split(" ").map(Number), y = h * (1 - c) / 2, m = h * (0.5 + c * 0.6), k = h * (0.2 + g * 0.8);
    return `M0 ${y}Q${w / 2} ${m - k} ${w} ${y}Q${w / 2} ${m + k} 0 ${y}Z`;
}
