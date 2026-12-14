.pragma library

function parseCpu(text) {
  var m = /^cpu\s+(.+)$/m.exec(String(text || ""))
  if (!m) return null
  var f = m[1].trim().split(/\s+/).map(Number)
  if (f.length < 4 || f.some(isNaN)) return null
  var idle = f[3] + (f[4] || 0)
  var total = 0
  for (var i = 0; i < Math.min(f.length, 8); i++) total += f[i]
  return { idle: idle, total: total }
}

function cpuPercent(prev, cur) {
  if (!prev || !cur) return 0
  var dt = cur.total - prev.total
  if (dt <= 0) return 0
  return Math.round(100 * (dt - (cur.idle - prev.idle)) / dt)
}

function meminfoValue(text, key) {
  var m = new RegExp("^" + key + ":\\s+(\\d+)", "m").exec(text)
  return m ? Number(m[1]) : -1
}

function parseMem(text) {
  var total = meminfoValue(String(text || ""), "MemTotal")
  var available = meminfoValue(String(text || ""), "MemAvailable")
  if (total <= 0 || available < 0) return null
  var used = total - available
  return { totalKb: total, usedKb: used, percent: Math.round(100 * used / total) }
}

function parseNetDev(text) {
  var rx = 0
  var tx = 0
  var lines = String(text || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var m = /^\s*([^:\s]+):\s*(.*)$/.exec(lines[i])
    if (!m || m[1] === "lo") continue
    var f = m[2].trim().split(/\s+/).map(Number)
    if (f.length < 9) continue
    rx += f[0]
    tx += f[8]
  }
  return { rx: rx, tx: tx }
}

function rate(prev, cur, seconds) {
  if (!prev || !cur || seconds <= 0) return { rx: 0, tx: 0 }
  return { rx: Math.max(0, (cur.rx - prev.rx) / seconds), tx: Math.max(0, (cur.tx - prev.tx) / seconds) }
}

function formatRate(bytesPerSecond) {
  if (bytesPerSecond < 1024) return Math.round(bytesPerSecond) + " B/s"
  if (bytesPerSecond < 1024 * 1024) return (bytesPerSecond / 1024).toFixed(1) + " KB/s"
  return (bytesPerSecond / 1024 / 1024).toFixed(1) + " MB/s"
}

function formatKb(kb) {
  return (kb / 1024 / 1024).toFixed(1) + " GiB"
}

function pushSample(history, value, max) {
  var out = history.slice(Math.max(0, history.length - max + 1))
  out.push(value)
  return out
}

function signalLevel(signal) {
  if (signal >= 75) return 3
  if (signal >= 50) return 2
  if (signal >= 25) return 1
  return 0
}

function workspaceList(workspaces, activeId) {
  return workspaces
    .filter(function(w) { return w.id > 0 })
    .sort(function(a, b) { return a.id - b.id })
    .map(function(w) { return { id: w.id, name: w.name, active: w.id === activeId, occupied: w.windows > 0 } })
}

function visibleWorkspaces(list, max) {
  if (list.length <= max) return { items: list, hiddenBefore: 0, hiddenAfter: 0 }
  var active = 0
  for (var i = 0; i < list.length; i++) if (list[i].active) active = i
  var start = Math.max(0, Math.min(active - Math.floor(max / 2), list.length - max))
  return { items: list.slice(start, start + max), hiddenBefore: start, hiddenAfter: list.length - start - max }
}

var BATTERY_LEVELS = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

function batteryGlyph(percent, charging) {
  if (charging) return "󰂄"
  if (percent < 10) return BATTERY_LEVELS[0]
  return BATTERY_LEVELS[Math.min(10, Math.round(percent / 10))]
}

function isoWeek(date) {
  var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
  var day = d.getUTCDay() || 7
  d.setUTCDate(d.getUTCDate() + 4 - day)
  var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
  return Math.ceil(((d - yearStart) / 86400000 + 1) / 7)
}
