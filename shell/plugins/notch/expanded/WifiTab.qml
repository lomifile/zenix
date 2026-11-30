import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.Commons

import "../sysstats.js" as Stats

Item {
  id: root

  required property var wifi
  required property var system

  readonly property var glyphs: ["󰤯", "󰤟", "󰤢", "󰤨"]
  readonly property var current: wifi.activeNetwork

  function activate(network) {
    if (network.active) wifi.disconnect(network.ssid)
    else if (network.known || !network.secured) wifi.connect(network.ssid, "")
    else Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/zenix-shell", "shell", "summon", "zenix.wifi", "{}"])
  }

  ColumnLayout {
    anchors.fill: parent
    spacing: Style.gapTight

    PanelHeader {
      Layout.fillWidth: true
      glyph: !root.wifi.radioEnabled ? "󰤮" : (root.current ? root.glyphs[Stats.signalLevel(root.current.signal)] : "󰤯")
      glyphColor: root.current ? Theme.accent : Theme.muted
      title: !root.wifi.radioEnabled ? "Wi-Fi off"
        : (root.current ? root.current.ssid : "Not connected")
      subtitle: "↓ " + Stats.formatRate(root.system.net.rx) + "   ↑ " + Stats.formatRate(root.system.net.tx)
        + (root.wifi.error.length > 0 ? "   ·  " + root.wifi.error : "")
      switchOn: root.wifi.radioEnabled
      actionGlyph: "󰑐"
      busy: root.wifi.scanning
      onSwitched: root.wifi.setRadio(!root.wifi.radioEnabled)
      onAction: root.wifi.rescan()
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Theme.separator
    }

    ListView {
      id: list
      Layout.fillWidth: true
      Layout.fillHeight: true
      clip: true
      spacing: 2
      boundsBehavior: Flickable.StopAtBounds
      visible: root.wifi.radioEnabled
      model: root.wifi.networks

      delegate: ListRow {
        required property var modelData
        width: ListView.view.width
        glyph: root.glyphs[Stats.signalLevel(modelData.signal)]
        glyphColor: modelData.active ? Theme.accent : Theme.muted
        title: modelData.ssid
        highlighted: modelData.active
        busy: { root.wifi.busyRevision; return root.wifi.isBusy(modelData.ssid) }
        trailing: (modelData.active ? "Connected" : (modelData.known ? "Saved" : ""))
          + (modelData.secured ? "  󰌾" : "")
        trailingColor: modelData.active ? Theme.accent : Theme.faint
        onActivated: root.activate(modelData)
      }
    }

    Text {
      Layout.fillWidth: true
      Layout.fillHeight: true
      visible: !root.wifi.radioEnabled || (root.wifi.ready && root.wifi.networks.length === 0)
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      text: !root.wifi.radioEnabled ? "Turn Wi-Fi on to see networks" : "No networks found"
      color: Theme.faint
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
  }
}
