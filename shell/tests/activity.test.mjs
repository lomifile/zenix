import { test } from "node:test";
import assert from "node:assert/strict";
import { load, plain } from "./load.mjs";

const act = load("plugins/notch/activity.js");
const cfg = load("services/config.js");
const notch = (over = {}) => cfg.notchSettings({ notch: over });

test("idle collapsed is collapsedWidth x barHeight", () => {
  assert.deepEqual(plain(act.notchSize("collapsed", "idle", notch(), 32)), { width: 380, height: 32 });
});

test("activity collapsed widens", () => {
  assert.deepEqual(plain(act.notchSize("collapsed", "media", notch(), 32)), { width: 380, height: 32 });
});

test("expanded uses expanded size", () => {
  assert.deepEqual(plain(act.notchSize("expanded", "media", notch(), 32)), { width: 720, height: 260 });
});

test("custom sizes are honoured", () => {
  const n = notch({ size: { collapsedWidth: 240, activityWidth: 400, expandedWidth: 680, expandedHeight: 260 } });
  assert.deepEqual(plain(act.notchSize("collapsed", "idle", n, 40)), { width: 240, height: 40 });
  assert.deepEqual(plain(act.notchSize("collapsed", "hud", n, 40)), { width: 400, height: 40 });
  assert.deepEqual(plain(act.notchSize("expanded", "idle", n, 40)), { width: 680, height: 260 });
});

test("expanded is never shorter than the bar", () => {
  const n = notch({ size: { expandedHeight: 10 } });
  assert.equal(act.notchSize("expanded", "idle", n, 32).height, 32);
});

const p = (identity, isPlaying, desktopEntry = "") => ({ identity, desktopEntry, isPlaying });

test("preferred playing wins over other playing", () => {
  assert.equal(act.selectPlayer([p("Firefox", true), p("Spotify", true)], ["spotify"]), 1);
});

test("playing beats preferred paused", () => {
  assert.equal(act.selectPlayer([p("Spotify", false), p("mpv", true)], ["spotify"]), 1);
});

test("preferred paused beats other paused", () => {
  assert.equal(act.selectPlayer([p("mpv", false), p("x", false, "spotify")], ["spotify"]), 1);
});

test("first player when nothing plays or is preferred", () => {
  assert.equal(act.selectPlayer([p("mpv", false), p("vlc", false)], ["spotify"]), 0);
});

test("media absent → -1", () => {
  assert.equal(act.selectPlayer([], ["spotify"]), -1);
});

test("case-insensitive preferred match", () => {
  assert.equal(act.selectPlayer([p("mpv", true), p("SPOTIFY", true)], ["Spotify"]), 1);
});

test("parseCava scales to 0..1", () => {
  assert.deepEqual(plain(act.parseCava("500;1000;0;", 3)), [0.5, 1, 0]);
});

test("parseCava pads to bars", () => {
  assert.deepEqual(plain(act.parseCava("1000;", 3)), [1, 0, 0]);
});

test("parseCava truncates to bars", () => {
  assert.deepEqual(plain(act.parseCava("100;200;300;400;", 2)), [0.1, 0.2]);
});

test("parseCava ignores garbage", () => {
  assert.deepEqual(plain(act.parseCava("x;;", 3)), [0, 0, 0]);
  assert.deepEqual(plain(act.parseCava("2000;-5;", 2)), [1, 0]);
});

const features = (over = {}) => ({ media: true, hud: true, notifications: true, battery: true, visualizer: true, ...over });
const state = (over = {}) => ({
  now: 10000,
  hud: { until: 0 },
  peek: null,
  battery: { present: true, charging: false, percent: 80, changedAt: -100000 },
  low: 20,
  media: { playing: false },
  features: features(),
  ...over,
});

test("idle when nothing happens", () => {
  assert.equal(act.resolveActivity(state()), "idle");
});

test("hud beats everything while live", () => {
  assert.equal(act.resolveActivity(state({
    hud: { until: 11000 }, peek: { until: 11000 }, media: { playing: true },
    battery: { present: true, charging: true, percent: 10, changedAt: 9999 },
  })), "hud");
});

test("hud expires", () => {
  assert.equal(act.resolveActivity(state({ hud: { until: 9000 } })), "idle");
});

test("notification beats media", () => {
  assert.equal(act.resolveActivity(state({ peek: { until: 12000 }, media: { playing: true } })), "notification");
});

test("expired peek falls through", () => {
  assert.equal(act.resolveActivity(state({ peek: { until: 9000 }, media: { playing: true } })), "media");
});

test("charging change shows battery for 4s then media", () => {
  const b = { present: true, charging: true, percent: 80, changedAt: 8000 };
  assert.equal(act.resolveActivity(state({ battery: b, media: { playing: true } })), "battery");
  assert.equal(act.resolveActivity(state({ now: 12001, battery: b, media: { playing: true } })), "media");
});

test("low battery does not take over the collapsed notch", () => {
  const b = { present: true, charging: false, percent: 5, changedAt: -100000 };
  assert.equal(act.resolveActivity(state({ battery: b, media: { playing: true } })), "media");
  assert.equal(act.resolveActivity(state({ battery: b })), "idle");
});

test("no battery → never battery activity", () => {
  const b = { present: false, charging: false, percent: 0, changedAt: 9999 };
  assert.equal(act.resolveActivity(state({ battery: b })), "idle");
});

test("disabled feature is skipped", () => {
  assert.equal(act.resolveActivity(state({ media: { playing: true }, features: features({ media: false }) })), "idle");
  assert.equal(act.resolveActivity(state({ hud: { until: 11000 }, features: features({ hud: false }) })), "idle");
  assert.equal(act.resolveActivity(state({ peek: { until: 11000 }, features: features({ notifications: false }) })), "idle");
  assert.equal(act.resolveActivity(state({ battery: { present: true, charging: false, percent: 5, changedAt: 9000 }, features: features({ battery: false }) })), "idle");
});

test("media absent → idle", () => {
  assert.equal(act.resolveActivity(state({ media: { playing: false } })), "idle");
});

const CRITICAL = 2;

test("normal notification peeks", () => {
  assert.equal(act.shouldPeek(1, features(), true), true);
  assert.equal(act.shouldPeek(0, features(), true), true);
});

test("critical notification does not peek", () => {
  assert.equal(act.shouldPeek(CRITICAL, features(), true), false);
});

test("peek gated by features.notifications", () => {
  assert.equal(act.shouldPeek(1, features({ notifications: false }), true), false);
});

test("no peek while the notch is off", () => {
  assert.equal(act.shouldPeek(1, features(), false), false);
});

test("knownTabs keeps order and drops unknown names", () => {
  assert.deepEqual(plain(act.knownTabs(["calendar", "nope", "home"])), ["calendar", "home"]);
});

test("knownTabs drops duplicates", () => {
  assert.deepEqual(plain(act.knownTabs(["home", "home"])), ["home"]);
});

test("knownTabs falls back to home when nothing is left", () => {
  assert.deepEqual(plain(act.knownTabs([])), ["home"]);
  assert.deepEqual(plain(act.knownTabs(["nope"])), ["home"]);
});

test("knownTabs accepts every notch tab", () => {
  assert.deepEqual(plain(act.knownTabs(["bluetooth", "wifi", "system", "calendar", "home"])), ["bluetooth", "wifi", "system", "calendar", "home"]);
});
