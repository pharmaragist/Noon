import QtQuick
import QtQuick.Shapes
import qs.common

Item {
    id: root

    enum Corner {
        TopLeft,
        TopRight,
        BottomLeft,
        BottomRight
    }

    property int size: Rounding.verylarge
    property color color: parent?.color ?? Colors.colLayer0
    property int corner: RoundCorner.TopLeft
    property int power: Mem.wm.rounding_power ?? 2

    width: size
    height: size

    Behavior on size {
        Anim {}
    }

    function cornerPoint() {
        switch (root.corner) {
        case RoundCorner.TopLeft:
            return Qt.point(0, 0);
        case RoundCorner.TopRight:
            return Qt.point(root.size, 0);
        case RoundCorner.BottomLeft:
            return Qt.point(0, root.size);
        case RoundCorner.BottomRight:
            return Qt.point(root.size, root.size);
        default:
            return Qt.point(0, 0);
        }
    }

    function curvePoints() {
        const r = root.size;
        const p = Math.max(1, root.power);
        const exp = 2.0 / p;
        const steps = Math.max(24, r);
        const pts = [];

        for (let i = 0; i <= steps; ++i) {
            const t = (i / steps) * (Math.PI / 2);
            const u = Math.pow(Math.cos(t), exp);
            const v = Math.pow(Math.sin(t), exp);

            switch (root.corner) {
            case RoundCorner.TopLeft:
                pts.push(Qt.point(r * (1 - u), r * (1 - v)));
                break;
            case RoundCorner.TopRight:
                pts.push(Qt.point(r * u, r * (1 - v)));
                break;
            case RoundCorner.BottomLeft:
                pts.push(Qt.point(r * (1 - u), r * v));
                break;
            case RoundCorner.BottomRight:
                pts.push(Qt.point(r * u, r * v));
                break;
            default:
                pts.push(Qt.point(r * (1 - u), r * (1 - v)));
                break;
            }
        }

        pts.push(cornerPoint());
        return pts;
    }

    Shape {
        id: shapeItem
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: root.color

            readonly property point origin: root.cornerPoint()
            startX: origin.x
            startY: origin.y

            PathPolyline {
                path: root.curvePoints()
            }
        }
    }
}
