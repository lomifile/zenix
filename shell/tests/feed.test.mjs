import { test } from "node:test";
import assert from "node:assert/strict";
import { load, plain } from "./load.mjs";

const feed = load("services/feed.js");

test("expiredIds returns ids whose deadline has passed", () => {
  assert.deepEqual(plain(feed.expiredIds({ 1: 100, 2: 300, 3: 200 }, 200, -1)).sort(), [1, 3]);
});

test("expiredIds never expires the held notification", () => {
  assert.deepEqual(plain(feed.expiredIds({ 1: 100, 2: 100 }, 500, 2)), [1]);
});

test("nextDeadline is the earliest unheld deadline", () => {
  assert.equal(feed.nextDeadline({ 1: 300, 2: 100, 3: 200 }, 2), 200);
});

test("nextDeadline is Infinity when nothing is pending", () => {
  assert.equal(feed.nextDeadline({}, -1), Infinity);
  assert.equal(feed.nextDeadline({ 4: 10 }, 4), Infinity);
});

test("deadlineFor gives a peeked notification at least the peek time", () => {
  assert.equal(feed.deadlineFor(1000, 5000, 4000), 6000);
  assert.equal(feed.deadlineFor(1000, 2000, 4000), 5000);
});
