import QtQuick

import qs.Commons

Canvas {
  id: root

  property var values: []
  property var secondary: []
  property real maximum: 100
  property bool autoScale: false
  property int capacity: 60
  property color color: Theme.accent
  property color secondaryColor: Theme.green

  readonly property real scale: {
    if (!autoScale) return maximum
    var top = 1
    for (var i = 0; i < values.length; i++) top = Math.max(top, values[i])
    for (var j = 0; j < secondary.length; j++) top = Math.max(top, secondary[j])
    return top * 1.15
  }

  onValuesChanged: requestPaint()
  onSecondaryChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onColorChanged: requestPaint()

  function trace(ctx, list, stroke, alpha) {
    if (list.length < 2) return
    var step = width / Math.max(1, capacity - 1)
    var x0 = width - (list.length - 1) * step
    var y = function(v) { return height - 1 - Math.min(1, v / scale) * (height - 2) }

    ctx.beginPath()
    ctx.moveTo(x0, height)
    for (var i = 0; i < list.length; i++) ctx.lineTo(x0 + i * step, y(list[i]))
    ctx.lineTo(x0 + (list.length - 1) * step, height)
    ctx.closePath()
    var fill = ctx.createLinearGradient(0, 0, 0, height)
    fill.addColorStop(0, Qt.rgba(stroke.r, stroke.g, stroke.b, alpha))
    fill.addColorStop(1, Qt.rgba(stroke.r, stroke.g, stroke.b, 0))
    ctx.fillStyle = fill
    ctx.fill()

    ctx.beginPath()
    for (var j = 0; j < list.length; j++) {
      if (j === 0) ctx.moveTo(x0, y(list[0]))
      else ctx.lineTo(x0 + j * step, y(list[j]))
    }
    ctx.strokeStyle = stroke
    ctx.lineWidth = 1.5
    ctx.lineJoin = "round"
    ctx.stroke()
  }

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    trace(ctx, secondary, secondaryColor, 0.18)
    trace(ctx, values, color, 0.32)
  }
}
