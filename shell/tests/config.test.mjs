import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { load, plain } from "./load.mjs";

const cfg = load("services/config.js");

test("missing keys use defaults", () => {
  const n = cfg.notchSettings({});
  assert.equal(n.size.expandedWidth, 720);
  assert.equal(n.hover.openDelay, 150);
  assert.equal(n.enabled, true);
});

test("partial notch section keeps sibling defaults", () => {
  const n = cfg.notchSettings({ notch: { size: { collapsedWidth: 240 } } });
  assert.equal(n.size.collapsedWidth, 240);
  assert.equal(n.size.activityWidth, 380);
});

test("local overrides repo", () => {
  const merged = cfg.deepMerge({ notch: { enabled: true, hud: { timeout: 1500 } } }, { notch: { enabled: false } });
  assert.deepEqual(plain(merged), { notch: { enabled: false, hud: { timeout: 1500 } } });
});

test("array replaces not merges", () => {
  const n = cfg.notchSettings({ notch: { absorb: ["clock"] } });
  assert.deepEqual(plain(n.absorb), ["clock"]);
});

test("wrong type falls back to default", () => {
  const n = cfg.notchSettings({ notch: { size: "big", tabs: "home" } });
  assert.equal(n.size.expandedWidth, 720);
  assert.deepEqual(plain(n.tabs), ["home", "system", "wifi", "bluetooth", "calendar"]);
});

test("bad json keeps previous", () => {
  assert.deepEqual(plain(cfg.parseOr("{", { a: 1 })), { a: 1 });
  assert.deepEqual(plain(cfg.parseOr("[1]", { a: 1 })), { a: 1 });
  assert.deepEqual(plain(cfg.parseOr("", { a: 1 })), { a: 1 });
  assert.deepEqual(plain(cfg.parseOr("   ", { a: 1 })), { a: 1 });
  assert.deepEqual(plain(cfg.parseOr("", {})), {});
  assert.deepEqual(plain(cfg.parseOr('{"b":2}', { a: 1 })), { b: 2 });
});

test("defaults match zenix.json", () => {
  const shipped = JSON.parse(readFileSync(new URL("../../zenix.json", import.meta.url), "utf8")).notch;
  assert.deepEqual(plain(cfg.notchSettings({})), shipped);
});
