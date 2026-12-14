import QtQuick

import qs.Commons

Row {
  id: root

  required property var media
  required property var cava
  property int bars: 4
  property int barHeight: 12

  property var fake: []
  readonly property bool live: cava.running && cava.levels.length > 0
  readonly property var levels: live ? cava.levels : fake

  spacing: 2
  height: barHeight

  Timer {
    interval: 120
    repeat: true
    running: root.visible && root.media.playing && !root.live
    onTriggered: {
      var out = []
      for (var i = 0; i < root.bars; i++) out.push(0.2 + Math.random() * 0.8)
      root.fake = out
    }
  }

  Repeater {
    model: root.bars

    delegate: Rectangle {
      required property int index
      readonly property real level: root.media.playing && index < root.levels.length ? root.levels[index] : 0.15
      y: root.barHeight - height
      width: 2.5
      radius: Style.radius > 0 ? 1.25 : 0
      height: Math.max(2, level * root.barHeight)
      color: Theme.accent
      Behavior on height { NumberAnimation { duration: 90 } }
    }
  }
}
