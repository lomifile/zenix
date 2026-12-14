import { test } from "node:test";
import assert from "node:assert/strict";
import { load, plain } from "./load.mjs";

const s = load("plugins/notch/sysstats.js");

const STAT1 = "cpu  100 0 100 800 0 0 0 0 0 0\ncpu0 50 0 50 400 0 0 0 0 0 0\n";
const STAT2 = "cpu  150 0 150 900 0 0 0 0 0 0\ncpu0 75 0 75 450 0 0 0 0 0 0\n";

test("parseCpu reads the aggregate line, iowait counted as idle", () => {
  assert.deepEqual(plain(s.parseCpu("cpu  10 0 10 70 10 0 0 0 0 0\n")), { idle: 80, total: 100 });
  assert.equal(s.parseCpu("garbage"), null);
});

test("cpuPercent is busy share of the delta", () => {
  assert.equal(s.cpuPercent(s.parseCpu(STAT1), s.parseCpu(STAT2)), 50);
  assert.equal(s.cpuPercent(null, s.parseCpu(STAT2)), 0);
  assert.equal(s.cpuPercent(s.parseCpu(STAT1), s.parseCpu(STAT1)), 0);
});

test("parseMem uses MemAvailable", () => {
  const m = plain(s.parseMem("MemTotal:       16000000 kB\nMemFree:  1000 kB\nMemAvailable:    4000000 kB\n"));
  assert.deepEqual(m, { totalKb: 16000000, usedKb: 12000000, percent: 75 });
  assert.equal(s.parseMem("nope"), null);
});

test("parseNetDev sums every interface but loopback", () => {
  const text = "Inter-|   Receive |  Transmit\n face |bytes packets|bytes\n" +
    "    lo: 500 1 0 0 0 0 0 0 500 1 0 0 0 0 0 0\n" +
    "  eth0: 1000 1 0 0 0 0 0 0 200 1 0 0 0 0 0 0\n" +
    " wlan0: 3000 1 0 0 0 0 0 0 800 1 0 0 0 0 0 0\n";
  assert.deepEqual(plain(s.parseNetDev(text)), { rx: 4000, tx: 1000 });
});

test("rate is bytes per second and never negative", () => {
  assert.deepEqual(plain(s.rate({ rx: 1000, tx: 100 }, { rx: 5000, tx: 300 }, 2)), { rx: 2000, tx: 100 });
  assert.deepEqual(plain(s.rate({ rx: 9000, tx: 900 }, { rx: 10, tx: 10 }, 2)), { rx: 0, tx: 0 });
  assert.deepEqual(plain(s.rate(null, { rx: 1, tx: 1 }, 2)), { rx: 0, tx: 0 });
});

test("formatRate picks a readable unit", () => {
  assert.equal(s.formatRate(512), "512 B/s");
  assert.equal(s.formatRate(2048), "2.0 KB/s");
  assert.equal(s.formatRate(5 * 1024 * 1024), "5.0 MB/s");
});

test("formatKb shows gibibytes with one decimal", () => {
  assert.equal(s.formatKb(8 * 1024 * 1024), "8.0 GiB");
});

test("pushSample keeps the newest max samples", () => {
  assert.deepEqual(plain(s.pushSample([1, 2, 3], 4, 3)), [2, 3, 4]);
  assert.deepEqual(plain(s.pushSample([], 1, 3)), [1]);
});

test("signalLevel maps 0..100 to four steps", () => {
  assert.equal(s.signalLevel(0), 0);
  assert.equal(s.signalLevel(30), 1);
  assert.equal(s.signalLevel(60), 2);
  assert.equal(s.signalLevel(90), 3);
});

test("workspaceList keeps normal workspaces sorted by id", () => {
  const ws = [{ id: 3, name: "3", windows: 0 }, { id: -98, name: "special:magic", windows: 1 }, { id: 1, name: "1", windows: 2 }];
  assert.deepEqual(plain(s.workspaceList(ws, 3)).map((w) => [w.id, w.active, w.occupied]), [[1, false, true], [3, true, false]]);
});

const ws = (n, active) => Array.from({ length: n }, (_, i) => ({ id: i + 1, name: String(i + 1), active: i + 1 === active, occupied: true }));

test("visibleWorkspaces shows everything when it fits", () => {
  const v = plain(s.visibleWorkspaces(ws(3, 2), 5));
  assert.deepEqual(v.items.map((w) => w.id), [1, 2, 3]);
  assert.equal(v.hiddenBefore, 0);
  assert.equal(v.hiddenAfter, 0);
});

test("visibleWorkspaces keeps the active one in a window and counts the rest", () => {
  const v = plain(s.visibleWorkspaces(ws(10, 7), 4));
  assert.deepEqual(v.items.map((w) => w.id), [5, 6, 7, 8]);
  assert.equal(v.hiddenBefore, 4);
  assert.equal(v.hiddenAfter, 2);
});

test("visibleWorkspaces clamps the window at both ends", () => {
  assert.deepEqual(plain(s.visibleWorkspaces(ws(10, 1), 4)).items.map((w) => w.id), [1, 2, 3, 4]);
  assert.deepEqual(plain(s.visibleWorkspaces(ws(10, 10), 4)).items.map((w) => w.id), [7, 8, 9, 10]);
});

test("visibleWorkspaces with no active workspace starts at the first", () => {
  const v = plain(s.visibleWorkspaces(ws(6, -1), 3));
  assert.deepEqual(v.items.map((w) => w.id), [1, 2, 3]);
  assert.equal(v.hiddenAfter, 3);
});

test("batteryGlyph steps with the level and shows charging", () => {
  assert.equal(s.batteryGlyph(100, false), "󰁹");
  assert.equal(s.batteryGlyph(55, false), "󰁿");
  assert.equal(s.batteryGlyph(5, false), "󰂎");
  assert.equal(s.batteryGlyph(40, true), "󰂄");
});

test("isoWeek follows ISO 8601, including year edges", () => {
  assert.equal(s.isoWeek(new Date(2026, 11, 14)), 51);
  assert.equal(s.isoWeek(new Date(2026, 0, 1)), 1);
  assert.equal(s.isoWeek(new Date(2027, 0, 1)), 53);
  assert.equal(s.isoWeek(new Date(2024, 11, 30)), 1);
});
