.pragma library

function expiredIds(deadlines, now, held) {
  var out = []
  for (var id in deadlines)
    if (Number(id) !== held && deadlines[id] <= now) out.push(Number(id))
  return out
}

function nextDeadline(deadlines, held) {
  var next = Infinity
  for (var id in deadlines)
    if (Number(id) !== held && deadlines[id] < next) next = deadlines[id]
  return next
}

function deadlineFor(now, timeout, peekTimeout) {
  return now + Math.max(timeout, peekTimeout)
}
