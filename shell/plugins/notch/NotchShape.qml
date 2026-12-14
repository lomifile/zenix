import QtQuick
import QtQuick.Shapes

Shape {
  id: root

  property real bodyWidth: 200
  property real bodyHeight: 32
  property real shoulder: 10
  property real radius: 14
  property color fill: "black"
  property color stroke: "transparent"

  readonly property real r: Math.min(radius, bodyHeight / 2, bodyWidth / 2)

  width: bodyWidth + shoulder * 2
  height: bodyHeight
  preferredRendererType: Shape.CurveRenderer

  ShapePath {
    fillColor: root.fill
    strokeWidth: root.stroke.a > 0 ? 1 : -1
    strokeColor: root.stroke
    startX: 0
    startY: 0

    PathLine { x: root.width; y: 0 }
    PathArc {
      x: root.width - root.shoulder; y: root.shoulder
      radiusX: root.shoulder; radiusY: root.shoulder
      direction: PathArc.Counterclockwise
    }
    PathLine { x: root.width - root.shoulder; y: root.height - root.r }
    PathArc {
      x: root.width - root.shoulder - root.r; y: root.height
      radiusX: root.r; radiusY: root.r
      direction: PathArc.Clockwise
    }
    PathLine { x: root.shoulder + root.r; y: root.height }
    PathArc {
      x: root.shoulder; y: root.height - root.r
      radiusX: root.r; radiusY: root.r
      direction: PathArc.Clockwise
    }
    PathLine { x: root.shoulder; y: root.shoulder }
    PathArc {
      x: 0; y: 0
      radiusX: root.shoulder; radiusY: root.shoulder
      direction: PathArc.Counterclockwise
    }
  }
}
