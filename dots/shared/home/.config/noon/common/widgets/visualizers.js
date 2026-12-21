.pragma library

function rgba(c, a) {
    return Qt.rgba(c.r, c.g, c.b, a);
}

function boost(val, maxVal, sens) {
    var norm = val / maxVal;
    if (norm <= 0) {
        return 0;
    }
    if (norm > 1) {
        norm = 1;
    }
    var out = Math.pow(norm, 0.72) * sens;
    return out > 1 ? 1 : out;
}

function computeMetrics(pts, maxVal, sens) {
    if (!pts || pts.length === 0 || maxVal <= 0) {
        return { lows: 0, avg: 0, highs: 0, peak: 0, level: 0 };
    }
    var n = pts.length;
    var lowEnd = Math.max(1, Math.floor(n * 0.3));
    var highStart = Math.floor(n * 0.55);
    var sum = 0;
    var lowSum = 0;
    var highSum = 0;
    var peak = 0;

    for (var i = 0; i < n; ++i) {
        var v = pts[i];
        sum += v;
        if (i < lowEnd) {
            lowSum += v;
        }
        if (i >= highStart) {
            highSum += v;
        }
        if (v > peak) {
            peak = v;
        }
    }

    var avgRaw = sum / n;
    var lowRaw = lowSum / lowEnd;
    var highRaw = highSum / Math.max(1, n - highStart);
    var blended = avgRaw * 0.35 + highRaw * 0.35 + peak * 0.30;

    return {
        lows: boost(lowRaw, maxVal, sens),
        avg: boost(avgRaw, maxVal, sens),
        highs: boost(highRaw, maxVal, sens),
        peak: boost(peak, maxVal, sens),
        level: boost(blended, maxVal, sens)
    };
}

function sampleBand(pts, n, maxVal, frac, sens) {
    var idx = Math.floor(frac * (n - 1));
    if (idx < 0) {
        idx = 0;
    } else if (idx >= n) {
        idx = n - 1;
    }
    return boost(pts[idx], maxVal, sens);
}

function softRadial(ctx, w, h, cx, cy, r, stops) {
    var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
    for (var i = 0; i < stops.length; ++i) {
        g.addColorStop(stops[i][0], stops[i][1]);
    }
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, w, h);
}

function pillSubpath(ctx, x, y, w, h) {
    var r = w * 0.5;
    ctx.moveTo(x, y + r);
    ctx.arc(x + r, y + r, r, Math.PI, 0, false);
    ctx.lineTo(x + w, y + h - r);
    ctx.arc(x + r, y + h - r, r, 0, Math.PI, false);
    ctx.closePath();
}

function drawFilled(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var step = w / (n - 1);

    ctx.beginPath();
    ctx.moveTo(0, h);
    for (var i = 0; i < n; ++i) {
        ctx.lineTo(i * step, h - boost(pts[i], maxVal, sens) * h);
    }
    ctx.lineTo(w, h);
    ctx.closePath();
    ctx.fillStyle = rgba(root.color, 0.15);
    ctx.fill();
}

function drawBars(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var spacing = root.thickBarSpacing;
    var barWidth = (w - (n - 1) * spacing) / n;
    var r = Math.min(root.thickBarCornerRadius, barWidth * 0.5);
    var minH = r * 2;
    var stride = barWidth + spacing;

    ctx.beginPath();
    for (var i = 0; i < n; ++i) {
        var x = i * stride;
        var barH = boost(pts[i], maxVal, sens) * h;
        if (barH < minH) {
            barH = minH;
        }
        var y = h - barH;
        var xr = x + barWidth;

        ctx.moveTo(x, h);
        ctx.lineTo(x, y + r);
        ctx.quadraticCurveTo(x, y, x + r, y);
        ctx.lineTo(xr - r, y);
        ctx.quadraticCurveTo(xr, y, xr, y + r);
        ctx.lineTo(xr, h);
        ctx.closePath();
    }
    ctx.fillStyle = root.color;
    ctx.fill();
}

function drawWaveform(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var c = root.color;
    var centerY = h * 0.5;
    var maxAmp = centerY * 0.85;
    var step = w / (n - 1);

    ctx.beginPath();
    ctx.moveTo(0, centerY);
    for (var i = 0; i < n; ++i) {
        ctx.lineTo(i * step, centerY - boost(pts[i], maxVal, sens) * maxAmp);
    }
    ctx.lineTo(w, centerY);
    ctx.closePath();
    ctx.fillStyle = rgba(c, 0.6);
    ctx.fill();

    ctx.beginPath();
    ctx.moveTo(0, centerY);
    for (var i = 0; i < n; ++i) {
        ctx.lineTo(i * step, centerY + boost(pts[i], maxVal, sens) * maxAmp);
    }
    ctx.lineTo(w, centerY);
    ctx.closePath();
    ctx.fillStyle = rgba(c, 0.2);
    ctx.fill();
}

function drawCapsuleWaves(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var spacing = root.thickBarSpacing;
    var barWidth = (w - (n - 1) * spacing) / n;
    var centerY = h * 0.5;
    var maxH = h * 0.88;
    var stride = barWidth + spacing;

    ctx.beginPath();
    for (var i = 0; i < n; ++i) {
        var totalH = boost(pts[i], maxVal, sens) * maxH;
        if (totalH < barWidth) {
            totalH = barWidth;
        }
        pillSubpath(ctx, i * stride, centerY - totalH * 0.5, barWidth, totalH);
    }
    ctx.fillStyle = root.color;
    ctx.fill();
}

function drawLineGlow(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var pad = 4;
    var base = h - pad;
    var usableH = Math.max(1, h - pad * 2);
    var step = w / (n - 1);

    ctx.strokeStyle = root.color;
    ctx.lineWidth = 2.5;
    ctx.lineCap = "round";
    ctx.lineJoin = "round";

    ctx.beginPath();
    var prevX = 0;
    var prevY = base - boost(pts[0], maxVal, sens) * usableH;
    ctx.moveTo(prevX, prevY);

    for (var i = 1; i < n - 1; ++i) {
        var x = i * step;
        var y = base - boost(pts[i], maxVal, sens) * usableH;
        ctx.quadraticCurveTo(prevX, prevY, (prevX + x) * 0.5, (prevY + y) * 0.5);
        prevX = x;
        prevY = y;
    }

    ctx.lineTo(w, base - boost(pts[n - 1], maxVal, sens) * usableH);
    ctx.stroke();
}

function drawNeuralMist(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var c1 = root.color;
    var c2 = root.secondaryColor;
    var pk = root.peakColor;
    var t = root.phase;
    var amp = root.level;

    var base = ctx.createLinearGradient(0, 0, 0, h);
    base.addColorStop(0.0, rgba(c1, 0));
    base.addColorStop(0.4, rgba(c1, 0.1 + amp * 0.22));
    base.addColorStop(0.8, rgba(c1, 0.36 + amp * 0.28));
    base.addColorStop(1.0, rgba(pk, 0.72 + amp * 0.24));
    ctx.fillStyle = base;
    ctx.fillRect(0, 0, w, h);

    var lobes = [
        [0.14, 0.96, 0.44, 0.08, 0.80, 0.2],
        [0.38, 0.94, 0.50, 0.34, 0.65, 1.5],
        [0.62, 0.95, 0.48, 0.66, 0.74, 2.9],
        [0.86, 0.97, 0.42, 0.92, 0.92, 4.1]
    ];

    for (var i = 0; i < lobes.length; ++i) {
        var l = lobes[i];
        var b = sampleBand(pts, n, maxVal, l[3], sens);
        var cx = (l[0] + Math.sin(t * l[4] + l[5]) * 0.07) * w;
        var cy = h * (l[1] - b * 0.22);
        var r = Math.max(w * l[2] * 0.85, h * (0.48 + b * 0.42));
        var a = 0.24 + b * 0.34;
        softRadial(ctx, w, h, cx, cy, r, [
            [0.0, rgba(pk, a)],
            [0.25, rgba(c2, a * 0.7)],
            [0.55, rgba(c1, a * 0.3)],
            [1.0, rgba(c1, 0)]
        ]);
    }

    var floor = ctx.createLinearGradient(0, 0, 0, h);
    floor.addColorStop(0.0, rgba(pk, 0));
    floor.addColorStop(0.74, rgba(pk, 0));
    floor.addColorStop(1.0, rgba(pk, 0.56 + amp * 0.22));
    ctx.fillStyle = floor;
    ctx.fillRect(0, 0, w, h);
}

function drawBottomGlow(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var c1 = root.color;
    var c2 = root.secondaryColor;
    var pk = root.peakColor;
    var t = root.phase;
    var amp = root.level;

    var base = ctx.createLinearGradient(0, 0, 0, h);
    base.addColorStop(0.0, rgba(c1, 0));
    base.addColorStop(0.38, rgba(c1, 0.06 + amp * 0.22));
    base.addColorStop(0.7, rgba(c1, 0.4 + amp * 0.32));
    base.addColorStop(0.92, rgba(c2, 0.72 + amp * 0.24));
    base.addColorStop(1.0, rgba(pk, 0.96));
    ctx.fillStyle = base;
    ctx.fillRect(0, 0, w, h);

    var pools = [
        [0.22, c1, 0.18, 0.72, 0.4],
        [0.50, c2, 0.50, 0.58, 2.0],
        [0.78, c1, 0.82, 0.84, 3.7]
    ];

    for (var i = 0; i < pools.length; ++i) {
        var p = pools[i];
        var b = sampleBand(pts, n, maxVal, p[2], sens);
        var cx = (p[0] + Math.sin(t * p[3] + p[4]) * 0.12) * w;
        var cy = h * (0.98 - b * 0.16);
        var r = Math.max(w * 0.38, h * (0.52 + b * 0.32));
        softRadial(ctx, w, h, cx, cy, r, [
            [0.0, rgba(p[1], 0.38 + amp * 0.3)],
            [0.35, rgba(p[1], 0.2 + amp * 0.16)],
            [0.7, rgba(p[1], 0.05)],
            [1.0, rgba(p[1], 0)]
        ]);
    }
}

function drawCloudOrb(root, ctx, w, h, n, maxVal) {
    var c1 = root.color;
    var c2 = root.secondaryColor;
    var c3 = root.tertiaryColor;
    var pk = root.peakColor;
    var t = root.phase;
    var amp = root.level;
    var cx = w * 0.5;
    var cy = h * 0.5;
    var baseR = Math.min(w, h) * (0.35 + amp * 0.07);
    var left = cx - baseR - 2;
    var top = cy - baseR - 2;
    var size = baseR * 2 + 4;

    ctx.beginPath();
    ctx.arc(cx, cy, baseR, 0, Math.PI * 2);
    ctx.clip();

    var sky = ctx.createLinearGradient(cx, cy - baseR, cx, cy + baseR);
    sky.addColorStop(0.0, pk);
    sky.addColorStop(0.32, c2);
    sky.addColorStop(0.68, c1);
    sky.addColorStop(1.0, c3);
    ctx.fillStyle = sky;
    ctx.fillRect(left, top, size, size);

    var puffs = [
        [-0.32, -0.44, 1.15, 0.42, 0.2, pk, 0.85],
        [0.28, -0.32, 1.08, 0.36, 1.8, pk, 0.72],
        [-0.10, -0.02, 1.02, 0.52, 3.1, c2, 0.52],
        [0.40, 0.16, 0.96, 0.46, 4.5, c2, 0.38],
        [-0.36, 0.46, 1.08, 0.48, 2.3, c1, 0.48],
        [0.22, 0.58, 1.02, 0.58, 0.9, c3, 0.36]
    ];

    for (var i = 0; i < puffs.length; ++i) {
        var p = puffs[i];
        var ang = t * p[3] + p[4];
        var px = cx + (p[0] + Math.cos(ang) * (0.14 + amp * 0.18)) * baseR;
        var py = cy + (p[1] + Math.sin(ang * 1.1 + i * 0.4) * (0.1 + amp * 0.16)) * baseR;
        var pr = p[2] * baseR;
        var col = p[5];
        var a = p[6];

        var rg = ctx.createRadialGradient(px, py, 0, px, py, pr);
        rg.addColorStop(0.0, rgba(col, a));
        rg.addColorStop(0.28, rgba(col, a * 0.68));
        rg.addColorStop(0.58, rgba(col, a * 0.28));
        rg.addColorStop(0.84, rgba(col, a * 0.06));
        rg.addColorStop(1.0, rgba(col, 0));
        ctx.fillStyle = rg;
        ctx.fillRect(left, top, size, size);
    }
}

function drawVoicePills(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var count = 4;
    var maxSpan = Math.min(w * 0.56, h * 0.9, 220);
    var gapRatio = 0.18;
    var pillW = maxSpan / (count + gapRatio * (count - 1));
    var gap = pillW * gapRatio;
    var totalW = pillW * count + gap * (count - 1);
    var startX = (w - totalW) * 0.5;
    var cy = h * 0.5;
    var amp = root.level;

    ctx.fillStyle = root.color;
    ctx.beginPath();
    for (var i = 0; i < count; ++i) {
        var b = sampleBand(pts, n, maxVal, i / (count - 1), sens);
        var ph = Math.max(pillW, pillW * (1.0 + Math.min(1.25, b * 1.05 + amp * 0.28)));
        pillSubpath(ctx, startX + i * (pillW + gap), cy - ph * 0.5, pillW, ph);
    }
    ctx.fill();
}

function drawWarmBars(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var c = root.tertiaryColor;
    var count = 7;
    var barW = Math.min(10, Math.max(5, w * 0.022));
    var gap = barW * 1.15;
    var totalW = count * barW + (count - 1) * gap;
    var startX = (w - totalW) * 0.5;
    var cy = h * 0.5;
    var maxH = h * 0.72;
    var weights = [0.46, 0.76, 0.95, 1.0, 0.92, 0.74, 0.44];
    var amp = root.level;

    softRadial(ctx, w, h, w * 0.5, cy, Math.max(totalW * 1.4, h * 0.6), [
        [0.0, rgba(c, 0.14 + amp * 0.24)],
        [0.55, rgba(c, 0.04)],
        [1.0, rgba(c, 0)]
    ]);

    var grad = ctx.createLinearGradient(0, cy - maxH * 0.5, 0, cy + maxH * 0.5);
    grad.addColorStop(0.0, rgba(root.peakColor, 0.9));
    grad.addColorStop(0.45, c);
    grad.addColorStop(1.0, rgba(root.color, 0.95));
    ctx.fillStyle = grad;

    ctx.beginPath();
    for (var i = 0; i < count; ++i) {
        var b = sampleBand(pts, n, maxVal, i / (count - 1), sens);
        var frac = 0.14 + weights[i] * (b * 0.8 + amp * 0.28);
        var bh = Math.max(barW, Math.min(maxH, frac * maxH));
        pillSubpath(ctx, startX + i * (barW + gap), cy - bh * 0.5, barW, bh);
    }
    ctx.fill();
}

function drawAmbientWash(root, ctx, w, h, n, maxVal) {
    var pts = root.points;
    var sens = root.sensitivity;
    var c1 = root.tertiaryColor;
    var c2 = root.secondaryColor;
    var pk = root.peakColor;
    var t = root.phase;
    var amp = root.level;
    var b1 = sampleBand(pts, n, maxVal, 0.22, sens);
    var b2 = sampleBand(pts, n, maxVal, 0.78, sens);

    var base = ctx.createLinearGradient(0, 0, 0, h);
    base.addColorStop(0.0, rgba(c1, 0));
    base.addColorStop(0.38, rgba(c1, 0.08 + amp * 0.2));
    base.addColorStop(0.76, rgba(c1, 0.34 + amp * 0.28));
    base.addColorStop(1.0, rgba(pk, 0.62 + amp * 0.2));
    ctx.fillStyle = base;
    ctx.fillRect(0, 0, w, h);

    var cx1 = (0.28 + Math.sin(t * 0.55) * 0.14) * w;
    var cx2 = (0.72 + Math.cos(t * 0.48) * 0.14) * w;

    softRadial(ctx, w, h, cx1, h * (0.94 - b1 * 0.2), Math.max(w * 0.52, h * 0.76), [
        [0.0, rgba(c1, 0.36 + amp * 0.3)],
        [0.45, rgba(c1, 0.16 + amp * 0.16)],
        [1.0, rgba(c1, 0)]
    ]);

    softRadial(ctx, w, h, cx2, h * (0.96 - b2 * 0.18), Math.max(w * 0.48, h * 0.72), [
        [0.0, rgba(c2, 0.32 + amp * 0.28)],
        [0.45, rgba(c2, 0.14 + amp * 0.14)],
        [1.0, rgba(c2, 0)]
    ]);
}
