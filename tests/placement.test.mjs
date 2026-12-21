import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const ctx = {};
vm.runInNewContext(readFileSync(new URL("../package/contents/ui/Components/scripts/util.js", import.meta.url), "utf8"), ctx);
const tile = (column, row) => ({ column, row, tileWidth: 2, tileHeight: 2 });
const tiles = [tile(0, 0), tile(0, 2), tile(4, 2)];
const model = {
  count: tiles.length,
  get: i => tiles[i],
  set: (i, update) => Object.assign(tiles[i], update),
};
assert.equal(ctx.moveTiles(model, 0, false, 0, 2), false);
assert.equal(ctx.moveTiles(model, 0, true, 3, 0), false);
assert.deepEqual(tiles, [tile(0, 0), tile(0, 2), tile(4, 2)]);
assert.equal(ctx.moveTiles(model, 0, true, 2, 0), true);
assert.deepEqual(tiles, [tile(2, 0), tile(2, 2), tile(4, 2)]);
assert.equal(ctx.fits(model, 2, 0, 2, 3, new Set([0])), false);
assert.deepEqual([tile(0, 2), tile(12, 1)].sort(ctx.readingOrder), [tile(12, 1), tile(0, 2)]);
assert.equal(ctx.localArgument("file:///My%20Tiles/Jack%27s%20%231.zip"), "'/My Tiles/Jack'\\''s #1.zip'");

const TileData = vm.runInContext("TileData", ctx);

// Writing the value a tile already has, saved or default, changes nothing.
const root = { model: { metadata: '{"name":"A"}' } };
const first = root.config = new TileData(root, { name: "", size: 1 });
root.config.name = "A";
root.config.size = 1;
assert.equal(root.config, first);
root.config.size = 2;
assert.notEqual(root.config, first);
assert.equal(root.model.metadata, '{"name":"A","size":2}');

const saved = { ...tile(0, 0), tileWidth: 5, tileHeight: 5, metadata: "{}" };
const config = new TileData({
  model: saved, index: 0,
  controller: { itemModel: model, updateGrid() {}, reportBlocked() {} },
  configChanged() {},
}, {});
config.width = 4;
config.height = 4;
assert.equal(saved.tileWidth, 4);
assert.equal(saved.tileHeight, 4);
config.width = 5;
config.height = 5;
assert.equal(saved.tileWidth, 4);
assert.equal(saved.tileHeight, 4);

// Against a cell by cell search, on random overlapping layouts.
let seed = 1;
const random = n => (seed = seed * 48271 % 2147483647) % n;
const modelOf = list => ({ count: list.length, get: i => list[i], set: (i, update) => Object.assign(list[i], update) });
for (let round = 0; round < 3000; round++) {
  const list = Array.from({ length: random(14) }, () => ({
    column: random(12), row: random(8), tileWidth: 1 + random(4), tileHeight: 1 + random(4) }));
  const width = 1 + random(5), height = 1 + random(4), columns = 5 + random(8);
  let expected = null;
  for (let row = 0; !expected; row++)
    for (let column = 0; column + width <= columns && !expected; column++)
      if (ctx.fits(modelOf(list), column, row, width, height)) expected = { column, row };
  assert.equal(JSON.stringify(ctx.firstFreeSpot(modelOf(list), width, height, columns)), JSON.stringify(expected));

  if (!list.length) continue;
  const index = random(list.length), grouping = random(2) === 1, column = random(12), row = random(10);
  const from = list[index], dx = column - from.column, dy = row - from.row;
  const moving = new Set(list.keys().filter(i => i === index || (grouping &&
    list[i].row >= from.row + from.tileHeight && list[i].column >= from.column && list[i].column < from.column + from.tileWidth)));
  const free = [...moving].every(i => ctx.fits(modelOf(list), list[i].column + dx, list[i].row + dy,
    list[i].tileWidth, list[i].tileHeight, moving));
  const after = list.map((t, i) => free && moving.has(i) ? { ...t, column: t.column + dx, row: t.row + dy } : { ...t });
  assert.equal(ctx.moveTiles(modelOf(list), index, grouping, column, row), free);
  assert.deepEqual(list, after);
}
