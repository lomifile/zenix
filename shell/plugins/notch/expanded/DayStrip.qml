import QtQuick

import qs.Commons

import "../calendar.js" as Cal

Item {
  id: root

  property date today: new Date()
  property int past: 7
  property int future: 14
  readonly property var days: Cal.dayWindow(today, past, future)
  readonly property int todayIndex: past
  readonly property var selected: days[Math.max(0, Math.min(list.currentIndex, days.length - 1))]

  property int cellWidth: 34

  function select(index) {
    list.currentIndex = Math.max(0, Math.min(days.length - 1, index))
  }

  function shift(delta) {
    select(list.currentIndex + delta)
  }

  function reset() {
    list.currentIndex = todayIndex
    list.positionViewAtIndex(todayIndex, ListView.Center)
  }

  implicitHeight: 50

  ListView {
    id: list

    anchors.fill: parent
    orientation: ListView.Horizontal
    clip: true
    model: root.days
    currentIndex: root.todayIndex
    snapMode: ListView.SnapToItem
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (width - root.cellWidth) / 2
    preferredHighlightEnd: (width + root.cellWidth) / 2
    highlightMoveDuration: Style.normal
    boundsBehavior: Flickable.StopAtBounds

    delegate: Item {
      id: cell

      required property var modelData
      required property int index

      readonly property bool isSelected: ListView.isCurrentItem

      width: root.cellWidth
      height: list.height

      Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Style.rowRadius
        color: cell.isSelected ? Theme.washStrong : (hover.hovered ? Theme.wash : "transparent")
      }

      Column {
        anchors.centerIn: parent
        spacing: 4

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: Qt.locale().dayName((cell.modelData.weekday + 1) % 7, Locale.ShortFormat).slice(0, 3)
          color: cell.isSelected || cell.modelData.isToday ? Theme.foreground : Theme.faint
          font.family: Style.hud ? Style.font.mono : Style.font.family
          font.pixelSize: Style.font.small - 1
          font.capitalization: Style.hud ? Font.AllUppercase : Font.Capitalize
          font.letterSpacing: Style.hud ? 0.9 : 0
        }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          width: 22
          height: 22
          radius: Style.radius > 0 ? 11 : 0
          color: cell.modelData.isToday ? Theme.accent : "transparent"

          Text {
            anchors.centerIn: parent
            text: cell.modelData.day
            color: cell.modelData.isToday ? Theme.accentForeground
              : (cell.isSelected ? Theme.foreground : Theme.muted)
            font.family: Style.hud ? Style.font.display : Style.font.family
            font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
            font.pixelSize: Style.hud ? Style.font.title + 1 : Style.font.body
            font.weight: cell.modelData.isToday || cell.isSelected ? Font.DemiBold : Font.Normal
          }
        }
      }

      HoverHandler { id: hover }
      TapHandler { onTapped: root.select(cell.index) }
    }
  }

  Rectangle {
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: 20
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Theme.surface }
      GradientStop { position: 1; color: "transparent" }
    }
  }

  Rectangle {
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: 20
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: "transparent" }
      GradientStop { position: 1; color: Theme.surface }
    }
  }
}
