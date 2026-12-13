.pragma library

// Pace for one rate-limit window, as CodexBar shows it: where usage would be
// now at an even burn, and whether the real usage runs ahead (deficit) or
// behind (reserve). Pure functions, so `node --test` can check them.

var HOUR = 3600 * 1000
var DAY = 24 * HOUR

function clamp(value, low, high) {
  return Math.min(high, Math.max(low, value))
}

// The window's start, from its reset time and the length its label names
// ("Session (5-hour)", "Weekly (7-day)", "Monthly"). Null when unknown.
function windowStart(label, resetMs) {
  var text = String(label || "")
  var m
  // "(300m)", "(5-hour)" or "(5h)", "(7-day)" or "(7d)".
  if ((m = /\((\d+)\s*m\)/i.exec(text))) return resetMs - Number(m[1]) * 60 * 1000
  if ((m = /\((\d+)(?:-hour|\s*h)\)/i.exec(text))) return resetMs - Number(m[1]) * HOUR
  if ((m = /\((\d+)(?:-day|\s*d)\)/i.exec(text))) return resetMs - Number(m[1]) * DAY
  if (/session/i.test(text)) return resetMs - 5 * HOUR
  if (/weekly/i.test(text)) return resetMs - 7 * DAY
  if (/daily/i.test(text)) return resetMs - DAY
  if (/monthly/i.test(text)) {
    var start = new Date(resetMs)
    start.setMonth(start.getMonth() - 1)
    return start.getTime()
  }
  return null
}

// One limit from an Omarchy usage record ({label, percent 0..1, resetsAt}).
// `available` is false when there is no reset time, the window length is
// unknown, or less than 3% of the window has passed (too early to judge).
function pace(limit, nowMs) {
  var used = clamp(Number(limit && limit.percent) || 0, 0, 1)
  var resetMs = Date.parse(String(limit && limit.resetsAt || ""))
  var result = { available: false, used: used, expected: 0, delta: 0, lasts: true, runsOutMs: 0, timeLeftMs: 0 }
  if (!isFinite(resetMs)) return result
  result.timeLeftMs = Math.max(0, resetMs - nowMs)
  var startMs = windowStart(limit.label || limit.title, resetMs)
  if (startMs === null || !(resetMs > startMs)) return result
  var elapsed = nowMs - startMs
  var fraction = elapsed / (resetMs - startMs)
  if (!(fraction >= 0.03) || fraction > 1) return result
  result.available = true
  result.expected = fraction
  result.delta = used - fraction
  // At the rate so far, how long until the window is used up.
  if (used >= 1) {
    result.lasts = false
    result.runsOutMs = 0
  } else if (used > 0) {
    var untilEmpty = (1 - used) / (used / elapsed)
    result.lasts = untilEmpty >= result.timeLeftMs
    result.runsOutMs = result.lasts ? 0 : untilEmpty
  }
  return result
}

// Rounded delta in whole percent: positive = deficit, negative = reserve.
function deltaPercent(p) {
  return Math.round(p.delta * 100)
}

// "1d 23h", "4h 10m", "12m".
function duration(ms) {
  var minutes = Math.max(0, Math.round(ms / 60000))
  var d = Math.floor(minutes / 1440)
  var h = Math.floor((minutes % 1440) / 60)
  var m = minutes % 60
  if (d > 0) return d + "d " + h + "h"
  if (h > 0) return h + "h " + m + "m"
  return m + "m"
}

// "Weekly (7-day)" -> "Weekly", "Session (5-hour)" -> "Session".
// OpenCode's "Rolling (5h)" is the session window, named as the Agents panel names it.
function shortLabel(label) {
  var text = String(label || "").replace(/\s*\([^)]*\)\s*$/, "").trim()
  return /^rolling$/i.test(text) ? "Session" : text
}

// The limit the bar shows for a record: the general weekly window if there
// is one, else the first general window, else the first of any.
function primaryLimit(limits) {
  if (!limits || !limits.length) return null
  var general = []
  for (var i = 0; i < limits.length; i++) if (!limits[i].title) general.push(limits[i])
  for (var j = 0; j < general.length; j++) if (/weekly/i.test(general[j].label)) return general[j]
  return general.length ? general[0] : limits[0]
}

if (typeof module !== "undefined") {
  module.exports = { windowStart: windowStart, pace: pace, deltaPercent: deltaPercent, duration: duration, shortLabel: shortLabel, primaryLimit: primaryLimit }
}
