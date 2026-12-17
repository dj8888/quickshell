import QtQuick
import QtQuick.Shapes
import qs.config

// Open left-edge contour of a pill-shaped panel, drawn only as a stroke:
// it leaves the pill's top edge, arcs to the vertical midline, and arcs back
// to the bottom edge with the same outer radius as the bar pill.
Shape {
    id: root

    property real strokeWidth: Theme.boundaryStrokeWidth
    property color strokeColor: Theme.text
    property real strokeOpacity: Theme.boundaryOpacity

    readonly property real _pillHeight: BarConfig.height
    readonly property real _outerRadius: Math.min(Theme.radius, _pillHeight / 2)
    readonly property real _centerRadius: _outerRadius - strokeWidth / 2
    readonly property real _halfStroke: strokeWidth / 2
    readonly property real _leftX: _halfStroke
    readonly property real _rightX: _halfStroke + _centerRadius
    readonly property real _topY: _halfStroke
    readonly property real _bottomY: _pillHeight - _halfStroke
    readonly property real _arcControl: _centerRadius * (1 - 0.5522847498)

    implicitWidth: _outerRadius + _halfStroke
    implicitHeight: _pillHeight
    opacity: strokeOpacity
    antialiasing: true
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: "transparent"
        strokeColor: root.strokeColor
        strokeWidth: root.strokeWidth
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin

        startX: root._rightX
        startY: root._topY

        PathCubic {
            x: root._leftX
            y: root._topY + root._centerRadius
            control1X: root._leftX + root._arcControl
            control1Y: root._topY
            control2X: root._leftX
            control2Y: root._topY + root._arcControl
        }

        PathCubic {
            x: root._rightX
            y: root._bottomY
            control1X: root._leftX
            control1Y: root._bottomY - root._arcControl
            control2X: root._leftX + root._arcControl
            control2Y: root._bottomY
        }
    }
}
