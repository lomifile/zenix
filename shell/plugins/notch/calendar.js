.pragma library

function pad(n) {
  return (n < 10 ? "0" : "") + n
}

function isoDate(d) {
  return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
}

function dayWindow(today, past, future) {
  var out = []
  var todayIso = isoDate(today)
  for (var offset = -past; offset <= future; offset++) {
    var d = new Date(today.getFullYear(), today.getMonth(), today.getDate() + offset)
    var iso = isoDate(d)
    out.push({ iso: iso, day: d.getDate(), month: d.getMonth(), year: d.getFullYear(), weekday: (d.getDay() + 6) % 7, isToday: iso === todayIso })
  }
  return out
}

function minutes(hhmm) {
  var m = /^(\d{1,2}):(\d{2})/.exec(String(hhmm || ""))
  return m ? Number(m[1]) * 60 + Number(m[2]) : -1
}

function eventsFor(payload, iso, todayIso) {
  var list = []
  if (payload && payload.days && typeof payload.days === "object") list = payload.days[iso] || []
  else if (payload && iso === todayIso) list = payload.events || []
  return list.slice().sort(function(a, b) { return minutes(a.time) - minutes(b.time) })
}

function isPast(event, nowMinutes) {
  var start = minutes(event.time)
  if (start < 0) return false
  var end = minutes(event.end)
  return (end >= 0 ? end : start) <= nowMinutes
}

function firstUpcoming(events, nowMinutes) {
  for (var i = 0; i < events.length; i++)
    if (minutes(events[i].time) >= 0 && !isPast(events[i], nowMinutes)) return i
  for (var j = 0; j < events.length; j++)
    if (minutes(events[j].time) < 0) return j
  return events.length - 1
}
