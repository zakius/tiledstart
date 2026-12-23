// Run: node tests/nearest-in-direction.test.mjs
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const ctx = {};
vm.runInNewContext(readFileSync(new URL("../package/contents/ui/Components/scripts/util.js", import.meta.url), "utf8").replace(".pragma library", ""), ctx);
const pick = (boxes, from, dir) => ctx.nearestInDirection(boxes, boxes[from], dir);
const tile = (x, y, w = 2, h = 2) => ({ x0: x, y0: y, x1: x + w, y1: y + h });
const RIGHT = { x: 1, y: 0 }, LEFT = { x: -1, y: 0 }, DOWN = { x: 0, y: 1 }, UP = { x: 0, y: -1 };

// Scattered layout the old row/column scan couldn't cross:
//   A A . . B B
//   A A C . B B
//   . . C . . .
//   . D D . . .
const tiles = [tile(0, 0), tile(4, 0), tile(2, 1, 1, 2), tile(1, 3, 2, 1)];
const [A, B, C, D] = [0, 1, 2, 3];

assert.equal(pick(tiles, A, RIGHT), C);    // C starts a row lower but overlaps A sideways
assert.equal(pick(tiles, C, RIGHT), B);
assert.equal(pick(tiles, A, DOWN), D);     // D is offset by a column
assert.equal(pick(tiles, D, UP), C);       // C touches D from above; A is a row further
assert.equal(pick(tiles, B, LEFT), C);
assert.equal(pick(tiles, A, UP), -1);
assert.equal(pick(tiles, A, LEFT), -1);

// Two small tiles beside a big one: the one level with its top wins.
const pair = [tile(0, 0), tile(2, 1, 1, 1), tile(2, 0, 1, 1)];
assert.equal(pick(pair, 0, RIGHT), 2);

// In line but further beats diagonal but nearer.
const line = [tile(0, 0), tile(3, 0), tile(2, 2)];
assert.equal(pick(line, 0, RIGHT), 1);

// zakius's launcher, 2026-09-23 (column, row; all 2x2 except the calendar).
const home = [tile(13, 2), tile(24, 3), tile(5, 5), tile(7, 5), tile(21, 5), tile(16, 8), tile(0, 7, 11, 8)];
const [GHOSTTY, DISCOVER, TIBIA_NO, TIBIA, FLOORP, FLADDER, CALENDAR] = home.keys();
assert.equal(pick(home, FLOORP, LEFT), TIBIA);     // same row, though Fladder is nearer
assert.equal(pick(home, FLADDER, UP), FLOORP);     // nothing in line; Floorp is nearest
assert.equal(pick(home, GHOSTTY, RIGHT), DISCOVER);
assert.equal(pick(home, DISCOVER, DOWN), FLOORP);
assert.equal(pick(home, TIBIA, DOWN), CALENDAR);

console.log("nearestInDirection: ok");

// First arrow: enter from the top-left corner. The vivobook, 2026-12-11:
// grampus is topmost but far right, Discover is nearer the corner.
const viv = [tile(8, 3), tile(21, 2, 4, 4)];
const fromLeft = { x0: -1, y0: 0, x1: 0, y1: 1 }, fromTop = { x0: 0, y0: -1, x1: 1, y1: 0 };
assert.equal(ctx.nearestInDirection(viv, fromLeft, RIGHT), 0);
assert.equal(ctx.nearestInDirection(viv, fromTop, DOWN), 0);
console.log("first arrow: ok");
