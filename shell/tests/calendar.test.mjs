import { test } from "node:test";
import assert from "node:assert/strict";
import { load, plain } from "./load.mjs";

const cal = load("plugins/notch/calendar.js");
const today = new Date(2026, 10, 30, 14, 0);

test("dayWindow spans a week back and two weeks ahead", () => {
  const days = plain(cal.dayWindow(today, 7, 14));
  assert.equal(days.length, 22);
  assert.equal(days[0].iso, "2026-11-23");
  assert.equal(days[7].iso, "2026-11-30");
  assert.equal(days[7].isToday, true);
  assert.equal(days[21].iso, "2026-12-14");
  assert.equal(days[8].day, 1);
});

test("dayWindow uses Monday-first weekday indexes", () => {
  const days = plain(cal.dayWindow(today, 0, 1));
  assert.equal(days[0].weekday, 0);
  assert.equal(days[1].weekday, 1);
});

test("isoDate pads month and day", () => {
  assert.equal(cal.isoDate(new Date(2026, 0, 5)), "2026-01-05");
});

test("eventsFor reads the day map", () => {
  const payload = { events: [], days: { "2026-12-01": [{ time: "09:00", end: "10:00", title: "A" }] } };
  assert.deepEqual(plain(cal.eventsFor(payload, "2026-12-01", "2026-11-30")).map((e) => e.title), ["A"]);
  assert.deepEqual(plain(cal.eventsFor(payload, "2026-12-02", "2026-11-30")), []);
});

test("eventsFor falls back to today's events for an old cache", () => {
  const payload = { events: [{ time: "09:00", title: "Old" }] };
  assert.deepEqual(plain(cal.eventsFor(payload, "2026-11-30", "2026-11-30")).map((e) => e.title), ["Old"]);
  assert.deepEqual(plain(cal.eventsFor(payload, "2026-12-01", "2026-11-30")), []);
});

test("eventsFor sorts all-day first, then by start time", () => {
  const payload = { days: { d: [{ time: "14:00", title: "B" }, { time: "", title: "All" }, { time: "09:00", title: "A" }] } };
  assert.deepEqual(plain(cal.eventsFor(payload, "d", "x")).map((e) => e.title), ["All", "A", "B"]);
});

test("minutes parses HH:MM and rejects junk", () => {
  assert.equal(cal.minutes("09:30"), 570);
  assert.equal(cal.minutes(""), -1);
  assert.equal(cal.minutes("x"), -1);
});

test("isPast uses the end time when there is one", () => {
  assert.equal(cal.isPast({ time: "09:00", end: "10:00" }, 600), true);
  assert.equal(cal.isPast({ time: "09:00", end: "10:00" }, 599), false);
  assert.equal(cal.isPast({ time: "09:00", end: "" }, 541), true);
  assert.equal(cal.isPast({ time: "", end: "" }, 1000), false);
});

test("firstUpcoming skips past and all-day events", () => {
  const events = [{ time: "", title: "All" }, { time: "08:00", end: "09:00" }, { time: "13:00", end: "14:00" }];
  assert.equal(cal.firstUpcoming(events, 600), 2);
  assert.equal(cal.firstUpcoming(events, 900), 0);
  assert.equal(cal.firstUpcoming([], 600), -1);
});
