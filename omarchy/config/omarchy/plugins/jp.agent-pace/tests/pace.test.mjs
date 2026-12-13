// node --test tests/pace.test.mjs
import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync } from "node:fs"

const src = readFileSync(new URL("../Pace.js", import.meta.url), "utf8").replace(/^\.pragma library\s*/, "")
const module = { exports: {} }
new Function("module", src)(module)
const P = module.exports
const DAY = 864e5, HOUR = 36e5
const reset = Date.parse("2026-12-10T00:00:00Z")

test("weekly window, half way, 40% used is 10% in reserve and lasts", () => {
  const p = P.pace({ label: "Weekly (7-day)", percent: 0.4, resetsAt: "2026-12-10T00:00:00Z" }, reset - 3.5 * DAY)
  assert.equal(p.available, true)
  assert.equal(P.deltaPercent(p), -10)
  assert.equal(p.lasts, true)
})

test("deficit that runs out before the reset", () => {
  const p = P.pace({ label: "Weekly (7-day)", percent: 0.7, resetsAt: "2026-12-10T00:00:00Z" }, reset - 3.5 * DAY)
  assert.equal(P.deltaPercent(p), 20)
  assert.equal(p.lasts, false)
  assert.ok(Math.abs(p.runsOutMs - 1.5 * DAY) < 1000) // 30% left at 0.2/day
})

test("session window from its label", () => {
  assert.equal(P.windowStart("Session (5-hour)", reset), reset - 5 * HOUR)
  assert.equal(P.windowStart("Session (300m)", reset), reset - 5 * HOUR)
  assert.equal(P.windowStart("Fable Weekly", reset), reset - 7 * DAY)
  assert.equal(P.windowStart("Rolling (5h)", reset), reset - 5 * HOUR) // OpenCode
  assert.equal(P.windowStart("Weekly (7d)", reset), reset - 7 * DAY)
  assert.equal(P.windowStart("Something else", reset), null)
})

test("too early in the window, or no reset time: no pace", () => {
  assert.equal(P.pace({ label: "Weekly (7-day)", percent: 0.01, resetsAt: "2026-12-10T00:00:00Z" }, reset - 6.9 * DAY).available, false)
  assert.equal(P.pace({ label: "Weekly (7-day)", percent: 0.5, resetsAt: "" }, reset).available, false)
})

test("primary limit prefers the general weekly window", () => {
  const limits = [{ label: "Session (5-hour)" }, { label: "Fable Weekly", title: "Fable Weekly" }, { label: "Weekly (7-day)" }]
  assert.equal(P.primaryLimit(limits).label, "Weekly (7-day)")
})

test("OpenCode's rolling window reads as Session", () => {
  assert.equal(P.shortLabel("Rolling (5h)"), "Session")
  assert.equal(P.shortLabel("Weekly (7-day)"), "Weekly")
})

test("durations", () => {
  assert.equal(P.duration(DAY + 23 * HOUR), "1d 23h")
  assert.equal(P.duration(4 * HOUR + 10 * 60000), "4h 10m")
  assert.equal(P.duration(12 * 60000), "12m")
})
