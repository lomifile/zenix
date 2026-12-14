import QtQuick
import Quickshell

import qs.Commons

import "../sysstats.js" as Stats

Item {
  id: root

  property var tabs: []
  property int current: 0
  property string dateFormat: "ddd d MMM"
  property string clockFormat: "HH:mm"

  signal picked(int index)

  readonly property var glyphs: ({ home: "󰋜", system: "󰓅", wifi: "󰖩", bluetooth: "󰂯", calendar: "󰃭" })
  readonly property var names: ({ home: "Home", system: "System", wifi: "Wi-Fi", bluetooth: "Bluetooth", calendar: "Calendar" })

  implicitHeight: Style.hud ? 71 : 24

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Column {
    anchors.fill: parent
    visible: Style.hud

    Item {
      width: parent.width
      height: 36

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Style.pad
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.locale().toString(clock.date, "ddd").toUpperCase()
        color: Theme.muted
        font.family: Style.font.mono
        font.pixelSize: Style.font.small
        font.letterSpacing: 0.9
      }

      Row {
        anchors.centerIn: parent
        spacing: 10

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: Qt.locale().toString(clock.date, root.clockFormat)
          color: Theme.foreground
          font.family: Style.font.display
          font.variableAxes: ({ "wdth": Style.font.displayStretch })
          font.pixelSize: 22
          font.weight: Font.DemiBold
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: Qt.locale().toString(clock.date, root.dateFormat)
          color: Theme.muted
          font.family: Style.font.accent
          font.italic: Style.font.accentItalic
          font.pixelSize: 17
          font.capitalization: Font.Capitalize
        }
      }

      Text {
        anchors.right: parent.right
        anchors.rightMargin: Style.pad
        anchors.verticalCenter: parent.verticalCenter
        text: "W" + Stats.isoWeek(clock.date)
        color: Theme.muted
        font.family: Style.font.mono
        font.pixelSize: Style.font.small
        font.letterSpacing: 0.9
      }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.separator }

    Row {
      width: parent.width
      height: 33

      Repeater {
        model: root.tabs

        delegate: Rectangle {
          required property var modelData
          required property int index
          width: root.width / Math.max(1, root.tabs.length)
          height: parent.height
          color: index === root.current ? Theme.accent : (hudHover.hovered ? Theme.wash : "transparent")

          Text {
            anchors.centerIn: parent
            text: (root.names[modelData] || modelData).toUpperCase()
            color: index === root.current ? Theme.accentForeground : Theme.muted
            font.family: Style.font.mono
            font.pixelSize: Style.font.small
            font.letterSpacing: 0.9
            font.weight: index === root.current ? Font.DemiBold : Font.Normal
          }

          Rectangle {
            anchors.right: parent.right
            width: 1
            height: parent.height
            visible: index < root.tabs.length - 1
            color: Theme.separator
          }

          HoverHandler { id: hudHover; cursorShape: Qt.PointingHandCursor }
          TapHandler { onTapped: root.picked(index) }
        }
      }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.separator }
  }

  Row {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.gapTight
    visible: root.tabs.length > 1 && !Style.hud

    Repeater {
      model: root.tabs

      delegate: Rectangle {
        required property var modelData
        required property int index
        width: 30
        height: 24
        radius: Style.radius > 0 ? 12 : 0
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
    visible: !Style.hud
    text: Qt.locale().toString(clock.date, root.dateFormat) + "   " + Qt.locale().toString(clock.date, root.clockFormat)
    color: Theme.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    font.weight: Font.Medium
    font.capitalization: Font.Capitalize
  }
}
