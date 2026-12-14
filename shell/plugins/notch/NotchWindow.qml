import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.Commons
import qs.services

import "activity.js" as Activity
import "collapsed"
import "expanded"

Scope {
  id: root

  required property var screen
  property bool active: true

  readonly property var notch: ZenixConfig.notch
  readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
  readonly property string monitorName: monitor ? monitor.name : ""
  readonly property bool focused: Hyprland.focusedMonitor !== null && Hyprland.focusedMonitor.name === monitorName

  property bool hoverOpen: false
  property bool pinned: false
  readonly property bool expanded: hoverOpen || pinned
  readonly property bool hidden: notch.hideOnFullscreen
    && monitor !== null && monitor.activeWorkspace !== null
    && monitor.activeWorkspace.hasFullscreen === true

  property var media: null
  property var cava: null
  property var osd: null
  property var battery: null
  property var system: null
  property var desktop: null
  property var wifi: null
  property var bluetooth: null

  function openTab(name) {
    var index = tabs.indexOf(name)
    if (index >= 0) tabIndex = index
  }
  property var peek: null
  property bool peekHeld: false

  readonly property var tabs: Activity.knownTabs(notch.tabs)
  property int tabIndex: 0
  readonly property string currentTab: tabs[Math.min(tabIndex, tabs.length - 1)]

  function switchTab(delta) {
    tabIndex = (Math.min(tabIndex, tabs.length - 1) + delta + tabs.length) % tabs.length
  }

  function showPeek(notification) {
    peekHeld = false
    peek = { notification: notification, until: Date.now() + notch.notifications.peekTimeout }
  }

  function clearPeek() {
    peekHeld = false
    peek = null
  }

  onPeekHeldChanged: {
    if (peekHeld && peek && peek.notification) NotificationFeed.held = peek.notification.id
    else if (NotificationFeed.held !== -1 && (!peek || !peek.notification || NotificationFeed.held === peek.notification.id)) NotificationFeed.held = -1
  }

  onExpandedChanged: {
    if (expanded && activity === "notification") {
      peekHeld = true
    } else if (!expanded && peekHeld) {
      peekHeld = false
      if (peek) peek = { notification: peek.notification, until: Date.now() + 1500 }
    }
  }

  Connections {
    target: root.peek ? root.peek.notification : null
    function onClosed() { root.clearPeek() }
  }

  property real now: Date.now()
  readonly property var hudState: osd && focused ? osd.hud : ({ kind: "volume", value: 0, muted: false, until: 0 })
  readonly property var batteryState: battery ? battery.snapshot() : ({ present: false, charging: false, percent: 0, changedAt: -1e12 })
  readonly property string activity: Activity.resolveActivity({
    now: now,
    hud: hudState,
    peek: peekHeld && peek ? { until: Infinity } : peek,
    battery: batteryState,
    low: notch.battery.low,
    media: { playing: media ? media.playing : false },
    features: notch.features
  })

  onHudStateChanged: Qt.callLater(tick)
  onPeekChanged: Qt.callLater(tick)
  onBatteryStateChanged: Qt.callLater(tick)

  function tick() {
    now = Date.now()
    var next = Infinity
    var deadlines = [hudState.until, peek ? peek.until : 0, batteryState.changedAt + Activity.BATTERY_FLASH]
    for (var i = 0; i < deadlines.length; i++)
      if (deadlines[i] > now && deadlines[i] < next) next = deadlines[i]
    if (next < Infinity) {
      expiry.interval = Math.max(16, next - now + 5)
      expiry.restart()
    }
  }

  Timer {
    id: expiry
    onTriggered: root.tick()
  }

  readonly property var target: Activity.notchSize(expanded ? "expanded" : "collapsed", activity, notch, ZenixConfig.waybarHeight)
  readonly property int shoulder: 0

  function togglePin() {
    pinned = !pinned
    if (!pinned) hoverOpen = false
  }

  function collapse() {
    pinned = false
    hoverOpen = false
  }

  function expand() {
    hoverOpen = true
  }

  function snapshot() {
    return { name: monitorName, expanded: expanded, pinned: pinned, hidden: hidden, activity: activity }
  }

  Timer {
    id: openTimer
    interval: root.notch.hover.openDelay
    onTriggered: root.hoverOpen = true
  }

  Timer {
    id: closeTimer
    interval: root.notch.hover.closeDelay
    onTriggered: if (!root.pinned) root.hoverOpen = false
  }

  PanelWindow {
    id: window

    screen: root.screen
    visible: root.active && root.notch.enabled && (!root.hidden || root.activity === "hud")

    anchors { top: true; left: true; right: true }
    implicitHeight: Math.max(root.notch.size.expandedHeight, ZenixConfig.waybarHeight) + 4
    color: "transparent"

    WlrLayershell.namespace: "zenix-notch"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    mask: Region { item: shape }

    HyprlandFocusGrab {
      windows: [window]
      active: root.pinned && window.visible
      onCleared: root.collapse()
    }

    NotchShape {
      id: shape

      anchors.top: parent.top
      anchors.horizontalCenter: parent.horizontalCenter

      shoulder: root.shoulder
      radius: root.expanded && Style.radius > 0 ? Style.radius + 8 : Style.radius
      fill: Theme.surface
      stroke: Style.hud ? Theme.border : "transparent"
      bodyWidth: root.target.width
      bodyHeight: root.target.height

      Behavior on bodyWidth {
        SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.25 }
      }
      Behavior on bodyHeight {
        SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.25 }
      }

      HoverHandler {
        id: notchHover
        onHoveredChanged: {
          if (hovered) {
            closeTimer.stop()
            if (!root.expanded && !idleBar.hoveringChip) openTimer.restart()
          } else {
            openTimer.stop()
            if (!root.pinned) closeTimer.restart()
          }
        }
      }

      TapHandler {
        acceptedButtons: Qt.LeftButton
        enabled: root.activity !== "notification" && !root.peekHeld && !idleBar.hoveringChip
        onTapped: {
          if (!root.pinned) {
            root.pinned = true
            root.hoverOpen = true
          }
        }
      }

      WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
          if (root.osd) root.osd.nudgeVolume(event.angleDelta.y > 0 ? 1 : -1)
        }
      }

      Item {
        id: body

        x: root.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        clip: true

        focus: root.pinned
        Keys.onPressed: function(event) {
          switch (event.key) {
          case Qt.Key_Escape:
            root.collapse()
            break
          case Qt.Key_Left:
          case Qt.Key_H:
            root.switchTab(-1)
            break
          case Qt.Key_Right:
          case Qt.Key_L:
            root.switchTab(1)
            break
          case Qt.Key_Space:
            if (root.media) root.media.toggle()
            break
          case Qt.Key_BracketLeft:
          case Qt.Key_K:
            if (root.currentTab !== "calendar") return
            calendarTab.shift(-1)
            break
          case Qt.Key_BracketRight:
          case Qt.Key_J:
            if (root.currentTab !== "calendar") return
            calendarTab.shift(1)
            break
          case Qt.Key_T:
            if (root.currentTab !== "calendar") return
            calendarTab.reset()
            break
          default:
            return
          }
          event.accepted = true
        }

        Item {
          id: collapsedLayer
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          height: ZenixConfig.waybarHeight
          opacity: root.expanded ? 0 : 1
          visible: opacity > 0
          Behavior on opacity { NumberAnimation { duration: Style.fast } }

          IdleBar {
            id: idleBar
            anchors.fill: parent
            onHoveringChipChanged: {
              if (hoveringChip) openTimer.stop()
              else if (notchHover.hovered && !root.expanded) openTimer.restart()
            }
            visible: root.activity === "idle" || root.activity === "media"
            media: root.notch.features.media ? root.media : null
            cava: root.cava
            desktop: root.desktop
            monitor: root.monitor
            battery: root.batteryState
            low: root.notch.battery.low
            clockFormat: root.notch.clock.format
            dateFormat: root.notch.clock.dateFormat
            showWorkspaces: root.notch.absorb.indexOf("hyprland/workspaces") !== -1
            showBattery: root.notch.absorb.indexOf("custom/battery") !== -1
          }

          HudActivity {
            anchors.fill: parent
            visible: root.activity === "hud"
            hud: root.hudState
          }

          BatteryActivity {
            anchors.fill: parent
            visible: root.activity === "battery"
            battery: root.batteryState
            low: root.notch.battery.low
            clockFormat: root.notch.clock.format
          }

          NotificationPeek {
            anchors.fill: parent
            visible: root.activity === "notification"
            notification: root.peek ? root.peek.notification : null
          }

        }

        Item {
          id: expandedLayer
          anchors.fill: parent
          anchors.margins: Style.hud ? 1 : Style.gapWide
          opacity: root.expanded ? 1 : 0
          visible: opacity > 0
          Behavior on opacity { NumberAnimation { duration: Style.normal } }

          NotificationPeek {
            anchors.fill: parent
            anchors.margins: Style.hud ? Style.gapWide : 0
            visible: root.peekHeld
            detailed: true
            notification: root.peek ? root.peek.notification : null
          }

          TabStrip {
            id: strip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            visible: !root.peekHeld
            tabs: root.tabs
            current: Math.min(root.tabIndex, root.tabs.length - 1)
            dateFormat: root.notch.clock.dateFormat
            clockFormat: root.notch.clock.format
            onPicked: function(index) { root.tabIndex = index }
          }

          Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: strip.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: Style.hud ? Style.gapWide : Style.gap
            anchors.leftMargin: Style.hud ? Style.gapWide : 0
            anchors.rightMargin: Style.hud ? Style.gapWide : 0
            anchors.bottomMargin: Style.hud ? Style.gapWide : 0
            visible: !root.peekHeld

            HomeTab {
              anchors.fill: parent
              visible: root.currentTab === "home"
              media: root.media
              osd: root.osd
              battery: root.batteryState
              desktop: root.desktop
              monitor: root.monitor
              wifi: root.wifi
              bluetooth: root.bluetooth
              onOpenTab: function(name) { root.openTab(name) }
            }

            SystemTab {
              anchors.fill: parent
              visible: root.currentTab === "system"
              system: root.system
            }

            WifiTab {
              anchors.fill: parent
              visible: root.currentTab === "wifi"
              wifi: root.wifi
              system: root.system
            }

            BluetoothTab {
              anchors.fill: parent
              visible: root.currentTab === "bluetooth"
              bluetooth: root.bluetooth
            }

            CalendarTab {
              id: calendarTab
              anchors.fill: parent
              visible: root.currentTab === "calendar"
              active: root.expanded && root.currentTab === "calendar"
            }
          }
        }
      }
    }
  }
}
