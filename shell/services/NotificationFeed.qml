pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

import "feed.js" as Feed

Singleton {
  id: service

  property var arrivals: ({})
  property int clock: 0

  readonly property var list: server.trackedNotifications
    ? server.trackedNotifications.values
    : []

  readonly property int defaultTimeout: 5000

  readonly property bool bannersSuppressed: ZenixConfig.notch.enabled
    && ZenixConfig.notch.features.notifications
    && ZenixConfig.notch.notifications.replaceBanners

  signal arrived(var notification)

  property var deadlines: ({})
  property int held: -1

  function schedule(notification, now) {
    var timeout = timeoutFor(notification)
    if (timeout <= 0) return
    deadlines[notification.id] = Feed.deadlineFor(now, timeout, ZenixConfig.notch.notifications.peekTimeout)
  }

  function rearm() {
    var next = Feed.nextDeadline(deadlines, held)
    if (next === Infinity) {
      expiryTimer.stop()
      return
    }
    expiryTimer.interval = Math.max(50, next - Date.now())
    expiryTimer.restart()
  }

  function sweep() {
    var ids = Feed.expiredIds(deadlines, Date.now(), held)
    for (var i = 0; i < ids.length; i++) {
      delete deadlines[ids[i]]
      for (var j = 0; j < list.length; j++)
        if (list[j].id === ids[i]) list[j].expire()
    }
    rearm()
  }

  onHeldChanged: rearm()

  onBannersSuppressedChanged: {
    if (bannersSuppressed) {
      var now = Date.now()
      for (var i = 0; i < list.length; i++)
        if (deadlines[list[i].id] === undefined) schedule(list[i], now)
    } else {
      deadlines = ({})
    }
    rearm()
  }

  Timer {
    id: expiryTimer
    onTriggered: service.sweep()
  }

  function timeoutFor(notification) {
    if (notification.urgency === NotificationUrgency.Critical) return 0
    if (notification.expireTimeout > 0) return notification.expireTimeout
    return defaultTimeout
  }

  function relativeTime(notification) {
    clock

    var at = arrivals[notification.id]
    if (!at) return "now"

    var seconds = Math.floor((Date.now() - at) / 1000)
    if (seconds < 45) return "now"

    var minutes = Math.round(seconds / 60)
    if (minutes < 60) return minutes + "m ago"

    return Math.round(minutes / 60) + "h ago"
  }

  function iconFor(notification) {
    if (notification.image && notification.image.length > 0) return notification.image

    var names = [notification.appIcon, notification.desktopEntry, notification.appName]
    for (var i = 0; i < names.length; i++) {
      var name = names[i]
      if (!name || name.length === 0) continue
      if (name.indexOf("/") === 0 || name.indexOf("file://") === 0) return name

      var resolved = Quickshell.iconPath(name, true)
      if (resolved && resolved.length > 0) return resolved
    }

    return ""
  }

  function label(notification) {
    if (notification.appName && notification.appName.length > 0) return notification.appName
    if (notification.desktopEntry && notification.desktopEntry.length > 0) return notification.desktopEntry
    return "Notification"
  }

  function defaultAction(notification) {
    var actions = notification.actions || []
    for (var i = 0; i < actions.length; i++) {
      if (actions[i].identifier === "default") return actions[i]
    }
    return null
  }

  function visibleActions(notification) {
    var out = []
    var actions = notification.actions || []
    for (var i = 0; i < actions.length; i++) {
      if (actions[i].identifier !== "default") out.push(actions[i])
    }
    return out
  }

  function activate(notification) {
    var action = defaultAction(notification)
    if (action) action.invoke()
    else notification.dismiss()
  }

  NotificationServer {
    id: server

    keepOnReload: false
    actionsSupported: true
    actionIconsSupported: false
    bodySupported: true
    bodyMarkupSupported: true
    imageSupported: true
    persistenceSupported: true

    onNotification: function (notification) {
      notification.tracked = true
      service.arrivals[notification.id] = Date.now()
      service.clock += 1
      if (service.bannersSuppressed) {
        service.schedule(notification, Date.now())
        service.rearm()
      }
      service.arrived(notification)
    }
  }

  Timer {
    interval: 30000
    repeat: true
    running: service.list.length > 0
    onTriggered: service.clock += 1
  }
}
