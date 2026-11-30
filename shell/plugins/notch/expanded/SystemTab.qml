import QtQuick
import QtQuick.Layouts
import Quickshell

import qs.Commons

import "../sysstats.js" as Stats

Item {
  id: root

  required property var system

  readonly property string btop: Quickshell.env("HOME") + "/.config/waybar/scripts/btop.sh"

  RowLayout {
    anchors.fill: parent
    spacing: Style.gap

    StatCard {
      Layout.fillWidth: true
      Layout.fillHeight: true
      glyph: "󰻠"
      label: "CPU"
      value: root.system.cpu + "%"
      detail: "60 s"
      tint: Theme.green
      onActivated: Quickshell.execDetached([root.btop, "1"])

      graph: Sparkline {
        anchors.fill: parent
        values: root.system.cpuHistory
        capacity: root.system.samples
        color: Theme.green
      }
    }

    StatCard {
      Layout.fillWidth: true
      Layout.fillHeight: true
      glyph: "󰘚"
      label: "Memory"
      value: root.system.mem ? root.system.mem.percent + "%" : "–"
      detail: root.system.mem
        ? Stats.formatKb(root.system.mem.usedKb) + " / " + Stats.formatKb(root.system.mem.totalKb)
        : ""
      tint: Theme.accent
      onActivated: Quickshell.execDetached([root.btop, "2"])

      graph: Sparkline {
        anchors.fill: parent
        values: root.system.memHistory
        capacity: root.system.samples
        color: Theme.accent
      }
    }

    StatCard {
      Layout.fillWidth: true
      Layout.fillHeight: true
      glyph: "󰛳"
      label: "Network"
      value: "↓ " + Stats.formatRate(root.system.net.rx)
      detail: "↑ " + Stats.formatRate(root.system.net.tx) + " upload"
      tint: Theme.amber
      onActivated: Quickshell.execDetached(["nm-connection-editor"])

      graph: Sparkline {
        anchors.fill: parent
        values: root.system.rxHistory
        secondary: root.system.txHistory
        capacity: root.system.samples
        autoScale: true
        color: Theme.amber
        secondaryColor: Theme.red
      }
    }
  }
}
