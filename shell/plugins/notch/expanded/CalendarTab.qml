import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.Commons
import qs.services

import "../calendar.js" as Cal

Item {
  id: root

  property bool active: false

  readonly property var selected: strip.selected
  readonly property string todayIso: Cal.isoDate(clock.date)
  readonly property bool selectedIsToday: selected !== undefined && selected.iso === todayIso
  readonly property bool selectedIsPast: selected !== undefined && selected.iso < todayIso
  readonly property int nowMinutes: clock.date.getHours() * 60 + clock.date.getMinutes()
  readonly property var events: selected ? Cal.eventsFor({ events: Agenda.events, days: Agenda.days }, selected.iso, todayIso) : []
  readonly property bool failed: Agenda.error.length > 0

  function shift(delta) {
    strip.shift(delta)
  }

  function reset() {
    strip.reset()
  }

  onActiveChanged: if (active) reset()
  onEventsChanged: Qt.callLater(scrollToUpcoming)

  function scrollToUpcoming() {
    var index = selectedIsToday ? Cal.firstUpcoming(events, nowMinutes) : 0
    if (index >= 0 && index < agenda.count) agenda.positionViewAtIndex(index, ListView.Beginning)
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: Style.gapTight

    RowLayout {
      Layout.fillWidth: true
      Layout.preferredHeight: 50
      Layout.maximumHeight: 50
      spacing: Style.gap

      Column {
        Layout.preferredWidth: 52
        Layout.alignment: Qt.AlignVCenter
        spacing: 0

        Text {
          text: root.selected
            ? Qt.locale().standaloneMonthName(root.selected.month, Locale.ShortFormat)
            : ""
          color: Theme.foreground
          font.family: Style.hud ? Style.font.display : Style.font.family
          font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
          font.pixelSize: Style.hud ? 26 : Style.font.title + 2
          font.weight: Font.DemiBold
          font.capitalization: Style.hud ? Font.AllUppercase : Font.Capitalize

          TapHandler { onTapped: root.reset() }
        }

        Text {
          text: root.selected ? root.selected.year : ""
          color: Theme.muted
          font.family: Style.hud ? Style.font.accent : Style.font.family
          font.italic: Style.hud && Style.font.accentItalic
          font.pixelSize: Style.hud ? Style.font.title + 2 : Style.font.title
          font.weight: Style.hud ? Font.Normal : Font.Light
        }
      }

      DayStrip {
        id: strip
        Layout.fillWidth: true
        Layout.preferredHeight: 50
        today: clock.date
      }
    }

    Item {
      Layout.fillWidth: true
      Layout.fillHeight: true

      ListView {
        id: agenda

        anchors.fill: parent
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        visible: !root.failed && root.events.length > 0
        model: root.events

        delegate: Rectangle {
          id: row

          required property var modelData

          readonly property bool allDay: Cal.minutes(modelData.time) < 0
          readonly property bool past: root.selectedIsPast
            || (root.selectedIsToday && Cal.isPast(modelData, root.nowMinutes))

          width: ListView.view.width
          height: 26
          radius: Style.rowRadius
          color: hover.hovered ? Theme.wash : "transparent"
          opacity: past ? 0.55 : 1

          Rectangle {
            id: bar
            anchors.left: parent.left
            anchors.leftMargin: Style.gapTight
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: parent.height - 10
            radius: Style.radius > 0 ? 1.5 : 0
            color: row.allDay ? Theme.green : Theme.accent
          }

          Text {
            anchors.left: bar.right
            anchors.leftMargin: Style.gap
            anchors.right: times.left
            anchors.rightMargin: Style.gap
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.title || ""
            elide: Text.ElideRight
            color: Theme.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.weight: Font.Medium
          }

          Text {
            id: times
            anchors.right: parent.right
            anchors.rightMargin: Style.gap
            anchors.verticalCenter: parent.verticalCenter
            text: row.allDay ? "All-day"
              : row.modelData.time + ((row.modelData.end || "").length > 0 ? " – " + row.modelData.end : "")
            color: row.allDay ? Theme.green : Theme.muted
            font.family: Style.font.mono
            font.pixelSize: Style.font.small
          }

          HoverHandler { id: hover }
          TapHandler { onTapped: Agenda.openWeb() }
        }
      }

      Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 10
        visible: agenda.visible && !agenda.atYBeginning
        gradient: Gradient {
          GradientStop { position: 0; color: Theme.surface }
          GradientStop { position: 1; color: "transparent" }
        }
      }

      Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 10
        visible: agenda.visible && !agenda.atYEnd
        gradient: Gradient {
          GradientStop { position: 0; color: "transparent" }
          GradientStop { position: 1; color: Theme.surface }
        }
      }

      Column {
        anchors.centerIn: parent
        visible: !root.failed && root.events.length === 0 && Agenda.loaded
        spacing: 2

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "󰃰"
          color: Theme.muted
          font.family: Style.font.mono
          font.pixelSize: 22
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: root.selectedIsToday ? "No events today" : "No events"
          color: Theme.foreground
          font.family: Style.hud ? Style.font.display : Style.font.family
          font.variableAxes: Style.hud ? ({ "wdth": Style.font.displayStretch }) : ({})
          font.pixelSize: Style.hud ? 20 : Style.font.body
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "Enjoy your free time!"
          color: Theme.faint
          font.family: Style.hud ? Style.font.accent : Style.font.family
          font.italic: Style.hud && Style.font.accentItalic
          font.pixelSize: Style.hud ? Style.font.body + 2 : Style.font.small
        }
      }

      Column {
        anchors.centerIn: parent
        width: parent.width
        visible: root.failed
        spacing: 2

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "󰃮"
          color: Theme.red
          font.family: Style.font.mono
          font.pixelSize: 20
        }

        Text {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: Agenda.error
          wrapMode: Text.Wrap
          color: Theme.muted
          font.family: Style.hud ? Style.font.mono : Style.font.family
          font.pixelSize: Style.font.small
        }
      }
    }
  }
}
