import QtQuick
import Quickshell

import qs.Commons

Item {
  id: root

  property var tabs: []
  property int current: 0
  property string dateFormat: "ddd d MMM"
  property string clockFormat: "HH:mm"

  signal picked(int index)

  readonly property var glyphs: ({ home: "󰋜", system: "󰓅", wifi: "󰖩", bluetooth: "󰂯", calendar: "󰃭" })

  implicitHeight: 24

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Row {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.gapTight
    visible: root.tabs.length > 1

    Repeater {
      model: root.tabs

      delegate: Rectangle {
        required property var modelData
        required property int index
        width: 30
        height: 24
        radius: 12
        color: index === root.current ? Theme.washStrong : (hover.hovered ? Theme.wash : "transparent")

        Text {
          anchors.centerIn: parent
          text: root.glyphs[modelData] || "?"
          color: index === root.current ? Theme.foreground : Theme.muted
          font.family: Style.font.mono
          font.pixelSize: 15
        }

        HoverHandler { id: hover }
        TapHandler { onTapped: root.picked(index) }
      }
    }
  }

  Text {
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: Qt.locale().toString(clock.date, root.dateFormat) + "   " + Qt.locale().toString(clock.date, root.clockFormat)
    color: Theme.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    font.weight: Font.Medium
    font.capitalization: Font.Capitalize
  }
}
