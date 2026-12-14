import QtQuick
import Quickshell

import qs.Commons

import "../sysstats.js" as Stats

Item {
  id: root

  property var desktop: null
  property var monitor: null
  property var battery: ({ present: false, charging: false, percent: 0 })
  property int low: 20
  property string clockFormat: "HH:mm"
  property string dateFormat: "ddd d MMM"
  property int maxWorkspaces: 5
  property bool showWorkspaces: true
  property bool showBattery: true
  property var media: null
  property var cava: null

  readonly property int activeWorkspace: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
  readonly property var shown: desktop
    ? Stats.visibleWorkspaces(Stats.workspaceList(desktop.workspaces(), activeWorkspace), maxWorkspaces)
    : ({ items: [], hiddenBefore: 0, hiddenAfter: 0 })
  property int hoveredChips: 0
  readonly property bool hoveringChip: hoveredChips > 0

  function focusHidden(before) {
    var all = desktop ? Stats.workspaceList(desktop.workspaces(), activeWorkspace) : []
    var first = shown.items.length > 0 ? shown.items[0].id : -1
    var last = shown.items.length > 0 ? shown.items[shown.items.length - 1].id : -1
    var target = -1
    for (var i = 0; i < all.length; i++) {
      if (before && all[i].id < first) target = all[i].id
      if (!before && all[i].id > last && target === -1) target = all[i].id
    }
    if (target !== -1) desktop.focusWorkspace(target)
  }

  readonly property bool critical: battery.present && !battery.charging && battery.percent <= low

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Text {
    anchors.left: parent.left
    anchors.leftMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    visible: !root.showWorkspaces
    text: Qt.locale().toString(clock.date, "ddd").toUpperCase()
    color: Theme.muted
    font.family: Style.font.mono
    font.pixelSize: Style.font.small
    font.letterSpacing: 0.9
  }

  Text {
    anchors.right: parent.right
    anchors.rightMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    visible: !(root.showBattery && root.battery.present)
    text: "W" + Stats.isoWeek(clock.date)
    color: Theme.muted
    font.family: Style.font.mono
    font.pixelSize: Style.font.small
    font.letterSpacing: 0.9
  }

  Row {
    anchors.left: parent.left
    anchors.leftMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    visible: root.showWorkspaces
    spacing: 3

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.shown.hiddenBefore > 0
      text: "‹" + root.shown.hiddenBefore
      color: beforeHover.hovered ? Theme.foreground : Theme.faint
      font.family: Style.font.family
      font.pixelSize: Style.font.small - 1

      HoverHandler {
        id: beforeHover
        onHoveredChanged: root.hoveredChips += hovered ? 1 : -1
      }
      TapHandler { onTapped: root.focusHidden(true) }
    }

    Repeater {
      model: root.shown.items

      delegate: Rectangle {
        required property var modelData
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: Style.radius > 0 ? 8 : 0
        color: modelData.active ? Theme.accent
          : (chipHover.hovered ? Theme.washBold : (modelData.occupied ? Theme.washStrong : Theme.wash))

        HoverHandler {
          id: chipHover
          cursorShape: Qt.PointingHandCursor
          onHoveredChanged: root.hoveredChips += hovered ? 1 : -1
        }
        TapHandler { onTapped: root.desktop.focusWorkspace(modelData.id) }
        Component.onDestruction: if (chipHover.hovered) root.hoveredChips -= 1

        Text {
          anchors.centerIn: parent
          text: modelData.name
          color: modelData.active ? Theme.accentForeground : (modelData.occupied ? Theme.foreground : Theme.faint)
          font.family: Style.font.family
          font.pixelSize: Style.font.small - 1
          font.weight: modelData.active ? Font.DemiBold : Font.Normal
        }
      }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.shown.hiddenAfter > 0
      text: "+" + root.shown.hiddenAfter
      color: afterHover.hovered ? Theme.foreground : Theme.faint
      font.family: Style.font.family
      font.pixelSize: Style.font.small - 1

      HoverHandler {
        id: afterHover
        onHoveredChanged: root.hoveredChips += hovered ? 1 : -1
      }
      TapHandler { onTapped: root.focusHidden(false) }
    }
  }

  Row {
    anchors.centerIn: parent
    spacing: Style.font.accentItalic ? 10 : 6

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: Qt.locale().toString(clock.date, root.dateFormat)
      color: Theme.muted
      font.family: Style.font.accent
      font.italic: Style.font.accentItalic
      font.pixelSize: Style.font.accentItalic ? Style.font.body + 2 : Style.font.small + 1
      font.capitalization: Font.Capitalize
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: Qt.locale().toString(clock.date, root.clockFormat)
      color: Theme.foreground
      font.family: Style.font.display
      font.variableAxes: ({ "wdth": Style.font.displayStretch })
      font.pixelSize: Style.font.displayStretch < 100 ? Style.font.title + 5 : Style.font.body
      font.weight: Font.DemiBold
    }

    MiniBars {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.media !== null && root.media.playing
      media: root.media
      cava: root.cava
      bars: Math.min(6, root.cava ? root.cava.bars : 4)
    }
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: Style.gapWide
    anchors.verticalCenter: parent.verticalCenter
    visible: root.battery.present && root.showBattery
    spacing: 3

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: Stats.batteryGlyph(root.battery.percent, root.battery.charging)
      color: root.battery.charging ? Theme.green : (root.critical ? Theme.red : Theme.foreground)
      font.family: Style.font.mono
      font.pixelSize: 15
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.battery.percent + "%"
      color: root.critical ? Theme.red : Theme.foreground
      font.family: Style.font.mono
      font.pixelSize: Style.font.small
    }
  }
}
