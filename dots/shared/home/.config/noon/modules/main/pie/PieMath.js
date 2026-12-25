.pragma library

function sliceSpan(count) {
    return count > 0 ? (2 * Math.PI) / count : 0;
}

function sliceCenter(idx, count) {
    return idx * sliceSpan(count) - Math.PI / 2;
}

function childSliceSpan(childCount) {
    if (childCount <= 0)
        return 0;
    return Math.min((2 * Math.PI) / Math.max(childCount, 6), 0.56);
}

function childSliceCenter(cIdx, childCount, parentIdx, parentCount) {
    const base = sliceCenter(parentIdx, parentCount);
    const span = childSliceSpan(childCount);
    return base + (cIdx - (childCount - 1) / 2) * span;
}

function angleDiff(a, b) {
    let d = a - b;
    while (d > Math.PI) d -= 2 * Math.PI;
    while (d < -Math.PI) d += 2 * Math.PI;
    return Math.abs(d);
}

function parentSliceIndex(angle, count) {
    if (count <= 0)
        return -1;
    let shifted = angle + Math.PI / 2;
    if (shifted < 0) shifted += 2 * Math.PI;
    const span = sliceSpan(count);
    return Math.floor(((shifted + span / 2) % (2 * Math.PI)) / span);
}

function nearestChildIndex(angle, childCount, parentIdx, parentCount) {
    let bestIdx = -1;
    let bestDiff = 999;
    for (let i = 0; i < childCount; ++i) {
        const d = angleDiff(angle, childSliceCenter(i, childCount, parentIdx, parentCount));
        if (d < bestDiff) {
            bestDiff = d;
            bestIdx = i;
        }
    }
    return bestIdx;
}

function bestByVector(dx, dy, count, angleFn) {
    let best = -1;
    let bestDot = -2;
    for (let i = 0; i < count; ++i) {
        const a = angleFn(i);
        const dot = Math.cos(a) * dx + Math.sin(a) * dy;
        if (dot > bestDot) {
            bestDot = dot;
            best = i;
        }
    }
    return best;
}
