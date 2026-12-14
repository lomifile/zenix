import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.Commons
import qs.Ui
import qs.services

Item {
  id: root

  property bool opened: false
  property int index: 0

  readonly property string zenixBin: Quickshell.env("HOME") + "/.local/bin/zenix"
  readonly property var notch: ZenixConfig.notch

  readonly property var knownTabs: ["home", "system", "wifi", "bluetooth", "calendar"]
  readonly property var tabLabels: ({ home: "Home", system: "System (CPU, memory, network)", wifi: "Wi-Fi", bluetooth: "Bluetooth", calendar: "Calendar" })
  readonly property var moduleLabels: ({
    "hyprland/workspaces": "Workspaces",
    "hyprland/window": "Window title",
    "clock": "Clock",
    "custom/agenda": "Agenda",
    "custom/cpu": "CPU",
    "custom/memory": "Memory",
    "network": "Network",
    "bluetooth": "Bluetooth",
    "custom/volume": "Volume",
    "custom/battery": "Battery",
    "hyprland/language": "Keyboard layout"
  })

  readonly property var rows: {
    var n = notch
    var out = []
    out.push({ section: "General" })
    out.push({ kind: "enabled", label: "Notch enabled", on: n.enabled })
    out.push({ kind: "bool", key: "notifications.replaceBanners", label: "Replace notification banners", on: n.notifications.replaceBanners })
    out.push({ kind: "bool", key: "hideOnFullscreen", label: "Hide over fullscreen windows", on: n.hideOnFullscreen })

    out.push({ section: "Features" })
    var features = [["media", "Now playing"], ["hud", "Volume and brightness HUD"], ["notifications", "Notification peek"], ["battery", "Battery activity"], ["visualizer", "Audio visualizer (cava)"]]
    for (var i = 0; i < features.length; i++)
      out.push({ kind: "bool", key: "features." + features[i][0], label: features[i][1], on: n.features[features[i][0]] })

    out.push({ section: "Taken from waybar" })
    for (var name in moduleLabels)
      out.push({ kind: "absorb", name: name, label: moduleLabels[name], on: n.absorb.indexOf(name) !== -1 })

    out.push({ section: "Tabs" })
    var ordered = n.tabs.filter(function(t) { return knownTabs.indexOf(t) !== -1 })
    var rest = knownTabs.filter(function(t) { return ordered.indexOf(t) === -1 })
    var all = ordered.concat(rest)
    for (var j = 0; j < all.length; j++)
      out.push({ kind: "tab", name: all[j], label: tabLabels[all[j]], on: ordered.indexOf(all[j]) !== -1 })
    return out
  }

  readonly property var selectable: {
    var out = []
    for (var i = 0; i < rows.length; i++) if (!rows[i].section) out.push(i)
    return out
  }

  readonly property int cursor: selectable[Math.max(0, Math.min(index, selectable.length - 1))]

  onCursorChanged: Qt.callLater(function() { if (list) list.positionViewAtIndex(Math.max(0, cursor - 1), ListView.Contain) })

  function open(payload) {
    index = 0
    opened = true
  }

  function close() {
    opened = false
  }

  function write(key, value) {
    Quickshell.execDetached([zenixBin, "config", "set", "notch." + key, JSON.stringify(value), "--local"])
  }

  function toggle(row) {
    if (!row || row.section) return
    switch (row.kind) {
    case "enabled":
      Quickshell.execDetached([zenixBin, "notch", row.on ? "off" : "on", "--quiet"])
      break
    case "bool":
      write(row.key, !row.on)
      break
    case "absorb":
      var absorb = notch.absorb.filter(function(m) { return m !== row.name })
      if (!row.on) absorb.push(row.name)
      write("absorb", absorb)
      break
    case "tab":
      var tabs = notch.tabs.filter(function(t) { return t !== row.name })
      if (!row.on) tabs.push(row.name)
      if (tabs.length > 0) write("tabs", tabs)
      break
    }
  }

  function moveTab(row, delta) {
    if (!row || row.kind !== "tab" || !row.on) return
    var tabs = notch.tabs.filter(function(t) { return knownTabs.indexOf(t) !== -1 })
    var at = tabs.indexOf(row.name)
    var to = at + delta
    if (at < 0 || to < 0 || to >= tabs.length) return
    tabs.splice(at, 1)
    tabs.splice(to, 0, row.name)
    write("tabs", tabs)
    index = Math.max(0, Math.min(selectable.length - 1, index + delta))
  }

  function move(delta) {
    index = Math.max(0, Math.min(selectable.length - 1, index + delta))
  }

  function handleKey(event) {
    var shift = event.modifiers & Qt.ShiftModifier
    switch (event.key) {
    case Qt.Key_J:
    case Qt.Key_Down:
      if (shift) moveTab(rows[cursor], 1)
      else move(1)
      break
    case Qt.Key_K:
    case Qt.Key_Up:
      if (shift) moveTab(rows[cursor], -1)
      else move(-1)
      break
    case Qt.Key_Space:
    case Qt.Key_Return:
    case Qt.Key_Enter:
      toggle(rows[cursor])
      break
    default:
      return
    }
    event.accepted = true
  }

  Overlay {
    opened: root.opened
    layerNamespace: "zenix-notch-settings"
    cardWidth: 460
    cardHeight: 700

    onDismissed: root.close()
    onKeyPressed: function(event) { root.handleKey(event) }

    ColumnLayout {
      anchors.fill: parent
      spacing: 0

      RowLayout {
        Layout.fillWidth: true
        Layout.margins: Style.pad
        Layout.bottomMargin: Style.gap

        Text {
          text: "Notch"
          color: Theme.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.title
          font.weight: Font.DemiBold
        }

        Item { Layout.fillWidth: true }

        Text {
          text: "saved to ~/.config/zenix/config.json"
          color: Theme.faint
          font.family: Style.font.family
          font.pixelSize: Style.font.small
        }
      }

      ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: Style.gap
        Layout.rightMargin: Style.gap
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows

          delegate: Item {
            id: row
            required property var modelData
            required property int index

            readonly property bool selected: index === root.cursor

            width: ListView.view.width
            height: modelData.section ? 28 : 30

            Text {
              visible: !!row.modelData.section
              anchors.left: parent.left
              anchors.leftMargin: Style.gap
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 4
              text: row.modelData.section || ""
              color: Theme.faint
              font.family: Style.font.family
              font.pixelSize: Style.font.small
              font.weight: Font.DemiBold
            }

            Rectangle {
              visible: !row.modelData.section
              anchors.fill: parent
              radius: Style.rowRadius
              color: row.selected ? Theme.selection : (hover.hovered ? Theme.washHover : "transparent")

              Text {
                anchors.left: parent.left
                anchors.leftMargin: Style.gap
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label || ""
                color: Theme.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.body
              }

              Rectangle {
                id: track
                anchors.right: parent.right
                anchors.rightMargin: Style.gap
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 18
                radius: Style.radius > 0 ? 9 : 0
                color: row.modelData.on ? Theme.accent : Theme.washStrong

                Rectangle {
                  x: row.modelData.on ? track.width - width - 2 : 2
                  anchors.verticalCenter: parent.verticalCenter
                  width: 14
                  height: 14
                  radius: Style.radius > 0 ? 7 : 0
                  color: row.modelData.on ? Theme.accentForeground : Theme.muted
                  Behavior on x { NumberAnimation { duration: Style.fast } }
                }
              }

              HoverHandler { id: hover }
              TapHandler {
                onTapped: {
                  root.index = root.selectable.indexOf(row.index)
                  root.toggle(row.modelData)
                }
              }
            }
          }
      }

      Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.separator
      }

      RowLayout {
        Layout.fillWidth: true
        Layout.margins: Style.pad
        Layout.topMargin: Style.gap
        Layout.bottomMargin: Style.gap
        spacing: Style.gapWide

        KeyHint { key: "␣"; label: "toggle" }
        KeyHint { key: "jk"; label: "move" }
        KeyHint { key: "⇧jk"; label: "reorder tab" }

        Item { Layout.fillWidth: true }

        KeyHint { key: "esc"; label: "close" }
      }
    }
  }
}
