import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.services

import "services"
import "../wifi" as WifiPlugin
import "../bluetooth" as BluetoothPlugin
import "activity.js" as Activity

Item {
  id: root

  property bool opened: false
  property var windows: ({})

  function open(payload) {
    opened = true
  }

  function close() {
    opened = false
  }

  function focusedWindow() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    if (windows[name]) return windows[name]
    for (var key in windows) return windows[key]
    return null
  }

  readonly property bool anyExpanded: {
    revision
    for (var key in windows) if (windows[key].expanded) return true
    return false
  }
  property int revision: 0

  onAnyExpandedChanged: if (anyExpanded) {
    wifiService.refresh()
    bluetoothService.refresh()
  }

  Media {
    id: mediaService
    tracking: root.anyExpanded
  }

  Cava {
    id: cavaService
    wanted: root.opened && ZenixConfig.notch.enabled && mediaService.playing
  }

  Osd {
    id: osdService
  }

  Battery {
    id: batteryService
  }

  System {
    id: systemService
  }

  Desktop {
    id: desktopService
  }

  WifiPlugin.WifiService {
    id: wifiService
    active: root.anyExpanded
  }

  BluetoothPlugin.BluetoothService {
    id: bluetoothService
    active: root.anyExpanded
  }

  Variants {
    model: Quickshell.screens

    delegate: NotchWindow {
      required property var modelData

      screen: modelData
      active: root.opened
      media: mediaService
      cava: cavaService
      osd: osdService
      battery: batteryService
      system: systemService
      desktop: desktopService
      wifi: wifiService
      bluetooth: bluetoothService
      onExpandedChanged: root.revision += 1

      Component.onCompleted: root.windows[monitorName || String(modelData.name)] = this
      Component.onDestruction: delete root.windows[monitorName || String(modelData.name)]
    }
  }

  Connections {
    target: NotificationFeed
    function onArrived(notification) {
      if (!root.opened) return
      if (!Activity.shouldPeek(notification.urgency, ZenixConfig.notch.features, ZenixConfig.notch.enabled)) return
      var w = root.focusedWindow()
      if (w) w.showPeek(notification)
    }
  }

  IpcHandler {
    target: "notch"

    function state(): string {
      var screens = []
      for (var key in root.windows) screens.push(root.windows[key].snapshot())
      return JSON.stringify({ enabled: ZenixConfig.notch.enabled, screens: screens })
    }

    function pin(): string {
      var w = root.focusedWindow()
      if (!w) return "no notch"
      w.togglePin()
      return "ok"
    }

    function expand(): string {
      var w = root.focusedWindow()
      if (!w) return "no notch"
      w.expand()
      return "ok"
    }

    function tab(name: string): string {
      var w = root.focusedWindow()
      if (!w) return "no notch"
      if (w.tabs.indexOf(name) === -1) return "unknown tab: " + name
      w.openTab(name)
      w.pinned = true
      w.hoverOpen = true
      return "ok"
    }

    function collapse(): string {
      var w = root.focusedWindow()
      if (!w) return "no notch"
      w.collapse()
      return "ok"
    }
  }
}
