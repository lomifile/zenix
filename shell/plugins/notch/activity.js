.pragma library

function notchSize(state, activity, notch, barHeight) {
  var size = notch.size
  if (state === "expanded")
    return { width: size.expandedWidth, height: Math.max(barHeight, size.expandedHeight) }
  return { width: activity === "idle" ? size.collapsedWidth : size.activityWidth, height: barHeight }
}

function isPreferred(player, preferred) {
  var names = [String(player.identity || "").toLowerCase(), String(player.desktopEntry || "").toLowerCase()]
  for (var i = 0; i < preferred.length; i++) {
    var want = String(preferred[i]).toLowerCase()
    if (want.length > 0 && names.indexOf(want) !== -1) return true
  }
  return false
}

function selectPlayer(players, preferred) {
  if (!players || players.length === 0) return -1
  var wanted = preferred || []
  var checks = [
    function(pl) { return pl.isPlaying && isPreferred(pl, wanted) },
    function(pl) { return pl.isPlaying },
    function(pl) { return isPreferred(pl, wanted) }
  ]
  for (var c = 0; c < checks.length; c++)
    for (var i = 0; i < players.length; i++)
      if (checks[c](players[i])) return i
  return 0
}

function parseCava(line, bars) {
  var parts = String(line || "").split(";")
  var out = []
  for (var i = 0; i < bars; i++) {
    var value = parseInt(parts[i], 10)
    out.push(isNaN(value) ? 0 : Math.min(1, Math.max(0, value / 1000)))
  }
  return out
}

var BATTERY_FLASH = 4000

function resolveActivity(s) {
  var f = s.features || {}
  if (f.hud && s.hud && s.hud.until > s.now) return "hud"
  if (f.notifications && s.peek && s.peek.until > s.now) return "notification"
  var b = s.battery
  if (f.battery && b && b.present) {
    if (s.now - b.changedAt < BATTERY_FLASH) return "battery"
  }
  if (f.media && s.media && s.media.playing) return "media"
  return "idle"
}

var URGENCY_CRITICAL = 2

function shouldPeek(urgency, features, enabled) {
  return enabled === true && features.notifications === true && urgency !== URGENCY_CRITICAL
}

var TABS = ["home", "system", "wifi", "bluetooth", "calendar"]

function knownTabs(list) {
  var out = []
  for (var i = 0; i < (list || []).length; i++)
    if (TABS.indexOf(list[i]) !== -1 && out.indexOf(list[i]) === -1) out.push(list[i])
  return out.length > 0 ? out : ["home"]
}
