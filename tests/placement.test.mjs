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
