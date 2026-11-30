.pragma library

var NOTCH_DEFAULTS = {
  enabled: true,
  absorb: ["hyprland/workspaces", "hyprland/window", "clock", "custom/cpu", "custom/memory", "network",
    "bluetooth", "custom/volume", "custom/battery", "hyprland/language", "custom/agenda"],
  size: { collapsedWidth: 380, activityWidth: 380, expandedWidth: 720, expandedHeight: 260 },
  hover: { openDelay: 150, closeDelay: 350 },
  tabs: ["home", "system", "wifi", "bluetooth", "calendar"],
  features: { media: true, hud: true, notifications: true, battery: true, visualizer: true },
  media: { preferredPlayers: ["spotify"], bars: 6 },
  hud: { timeout: 1500 },
  notifications: { peekTimeout: 4000, replaceBanners: true },
  battery: { low: 20 },
  clock: { format: "HH:mm", dateFormat: "ddd d MMM" },
  hideOnFullscreen: true
}

function isObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value)
}

function clone(value) {
  return JSON.parse(JSON.stringify(value))
}

function deepMerge(base, over) {
  var out = isObject(base) ? clone(base) : {}
  if (!isObject(over)) return out
  for (var key in over) {
    if (isObject(over[key]) && isObject(out[key])) out[key] = deepMerge(out[key], over[key])
    else out[key] = clone(over[key])
  }
  return out
}

function typed(defaults, over) {
  if (Array.isArray(defaults)) return Array.isArray(over) ? clone(over) : clone(defaults)
  if (isObject(defaults)) {
    var out = {}
    var source = isObject(over) ? over : {}
    for (var key in defaults) out[key] = typed(defaults[key], source[key])
    return out
  }
  return typeof over === typeof defaults ? over : defaults
}

function notchSettings(data) {
  return typed(NOTCH_DEFAULTS, isObject(data) ? data.notch : undefined)
}

function parseOr(text, previous) {
  if (!text || String(text).trim() === "") return previous
  try {
    var parsed = JSON.parse(text)
    return isObject(parsed) ? parsed : previous
  } catch (e) {
    return previous
  }
}
