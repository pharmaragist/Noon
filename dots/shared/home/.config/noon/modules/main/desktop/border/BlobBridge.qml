import QtQuick
import QtQuick.Shapes
import qs.common
import qs.common.utils

Item {
    id: root

    property Item a
    property Item b
    property Item hole
    property real reach: 24
    readonly property var link: {
        if (![a, b].every(o => o && o.open && o.e >= o.depth - 1))
            return null;
        const box = o => ({
                x0: Math.max(o.hit.x, hole.x),
                y0: Math.max(o.hit.y, hole.y),
                x1: Math.min(o.hit.x + o.hit.width, hole.x + hole.width),
                y1: Math.min(o.hit.y + o.hit.height, hole.y + hole.height)
            });
        const p = box(a), q = box(b);
        for (const [u, v] of [["x", "y"], ["y", "x"]]) {
            const u0 = u + "0", u1 = u + "1", v0 = v + "0", v1 = v + "1";
            const [first, second] = p[v0] <= q[v0] ? [p, q] : [q, p];
            const lo = Math.max(p[u0], q[u0]), hi = Math.min(p[u1], q[u1]);
            if (hi <= lo || second[v0] - first[v1] > reach)
                continue;
            const R = Math.min(Rounding.veryhuge, (hi - lo) / 2, (first[v1] - first[v0]) / 2, (second[v1] - second[v0]) / 2);
            const at = (s, t) => u === "x" ? Qt.point(s, t) : Qt.point(t, s);
            const fillet = (end, out) => {
                const d = (second[end] - first[end]) * out;
                const s = d < 0 ? second[end] : first[end];
                const t = d < 0 ? first[v1] : second[v0];
                const r = Math.min(R, Math.abs(d));
                return [at(s, t), at(s + out * r, t), at(s, t + (d < 0 ? r : -r))];
            };
            return {
                from: at(lo, Math.min(first[v1], second[v0]) - R),
                to: at(hi, Math.max(first[v1], second[v0]) + R),
                fillets: [fillet(u0, -1), fillet(u1, 1)]
            };
        }
        return null;
    }

    visible: !!link

    Rectangle {
        x: root.link?.from.x ?? 0
        y: root.link?.from.y ?? 0
        width: (root.link?.to.x ?? 0) - x
        height: (root.link?.to.y ?? 0) - y
        color: Colors.colLayer0
    }

    Repeater {
        model: 2

        Shape {
            id: corner

            required property int index
            readonly property var pts: root.link?.fillets[index] ?? [Qt.point(0, 0), Qt.point(0, 0), Qt.point(0, 0)]

            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: Colors.colLayer0
                strokeColor: "transparent"
                startX: corner.pts[0].x
                startY: corner.pts[0].y
                PathLine {
                    x: corner.pts[1].x
                    y: corner.pts[1].y
                }
                PathQuad {
                    x: corner.pts[2].x
                    y: corner.pts[2].y
                    controlX: corner.pts[0].x
                    controlY: corner.pts[0].y
                }
                PathLine {
                    x: corner.pts[0].x
                    y: corner.pts[0].y
                }
            }
        }
    }
}
