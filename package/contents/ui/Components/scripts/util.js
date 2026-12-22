// Modified by zakius for Tiled Start, 2026-12-23.
// Shared by every file that imports it: without this each tile made its own
// copy of all of this file's functions.
.pragma library

// The class of the configs of tiles with the same defaults object, which has
// an accessor for each of its keys. Accessors made per config were most of the
// cost of each config, and every change to a tile makes a new one.
const configClasses = new WeakMap();

function tileData(root, defaults) {
  let TileConfig = configClasses.get(defaults);
  if (!TileConfig) {
    TileConfig = class extends TileData {};
    for (const key of Object.keys(defaults)) {
      Object.defineProperty(TileConfig.prototype, key, {
        enumerable: true,
        get() {
          return this.metadata.hasOwnProperty(key) ? this.metadata[key] : defaults[key];
        },
        set(val) {
          // An editor's fields write their first value back as they load, and
          // each change makes every binding on the config run again.
          if (val === this[key] && typeof val !== "object") return;
          this.metadata[key] = val;
          this.model.metadata = JSON.stringify(this.metadata);
          this.setChange();
        },
      });
    }
    configClasses.set(defaults, TileConfig);
  }
  return new TileConfig(root, defaults);
}

// This keeps track of the tile config and automatically updates the model
class TileData {
  constructor(root, defaults) {
    this.root = root;
    this.model = root.model;
    this.tileDefaults = defaults;
    this.metadata = JSON.parse(this.model.metadata);
  }

  get height() {
    return this.model.tileHeight;
  }

  set height(value) {
    if (value === this.height) return;
    if (value > this.height && !fits(this.root.controller.itemModel, this.model.column, this.model.row,
              this.width, value, new Set([this.root.index]))) {
      this.root.controller.reportBlocked();
      this.root.configChanged();
      return;
    }
    this.model.tileHeight = value;
    this.root.controller.updateGrid();
    this.setChange();
  }

  get width() {
    return this.model.tileWidth;
  }

  set width(value) {
    if (value === this.width) return;
    if (value > this.width && !fits(this.root.controller.itemModel, this.model.column, this.model.row,
              value, this.height, new Set([this.root.index]))) {
      this.root.controller.reportBlocked();
      this.root.configChanged();
      return;
    }
    this.model.tileWidth = value;
    this.root.controller.updateGrid();
    this.setChange();
  }

  // QML bindings ignore a property set to the object it already holds, so
  // each change needs a new config and a new tileData (for API 0.9 tiles).
  setChange() {
    this.root.config = tileData(this.root, this.tileDefaults);
    this.root.tileData = this.root.config.metadata;
  }
}

/**
 * Picks the tile an arrow key moves to, like the Windows Start screen.
 * Among tiles lying wholly on the arrow's side, ones in line with the
 * current tile (overlapping it on the other axis) always win. Otherwise the
 * nearest wins, weighted as in Android's FocusFinder. On a tie, the tile
 * whose leading edge lines up with the current one wins.
 *
 * @param {Array<{x0, y0, x1, y1}>} boxes Tile rectangles in grid cells, end exclusive.
 * @param {{x0, y0, x1, y1}} from The current tile's rectangle.
 * @param {{x: number, y: number}} dir A unit direction, e.g. {x: 1, y: 0} for Right.
 * @returns {number} Index into boxes, or -1 if no tile lies that way.
 */
function nearestInDirection(boxes, from, dir) {
  let best = -1;
  let bestScore;
  boxes.forEach((b, i) => {
    const gap = dir.x > 0 ? b.x0 - from.x1 : dir.x < 0 ? from.x0 - b.x1
              : dir.y > 0 ? b.y0 - from.y1 : from.y0 - b.y1;
    if (gap < 0) return; // overlaps or lies behind, including `from` itself
    const [a0, a1, c0, c1] = dir.x ? [from.y0, from.y1, b.y0, b.y1] : [from.x0, from.x1, b.x0, b.x1];
    const inLine = c0 < a1 && a0 < c1;
    const offset = (c0 + c1 - a0 - a1) / 2; // between centres
    const score = [inLine ? 0 : 1, 13 * gap * gap + offset * offset, Math.abs(c0 - a0)];
    if (best < 0 || (score[0] - bestScore[0] || score[1] - bestScore[1] || score[2] - bestScore[2]) < 0) {
      best = i;
      bestScore = score;
    }
  });
  return best;
}

function fits(model, column, row, width, height, moving) {
  if (column < 0 || row < 0 || width < 1 || height < 1) return false;
  for (let i = 0; i < model.count; i++) {
    if (moving && moving.has(i)) continue;
    const t = model.get(i);
    if (column < t.column + t.tileWidth && t.column < column + width &&
        row < t.row + t.tileHeight && t.row < row + height) return false;
  }
  return true;
}

// Every tile's place as plain numbers, for loops that compare many tiles:
// each read through model.get() costs far more than the comparison.
function places(model) {
  const list = [];
  for (let i = 0; i < model.count; i++) {
    const t = model.get(i);
    list.push({ index: i, left: t.column, top: t.row,
                right: t.column + t.tileWidth, bottom: t.row + t.tileHeight });
  }
  return list;
}

// The first spot free for a tile of this size, scanning rows top to bottom.
// One pass over the tiles per row: from left to right, each tile in the way
// pushes the spot past its right edge.
function firstFreeSpot(model, width, height, columns) {
  const tiles = places(model).sort((a, b) => a.left - b.left);
  for (let row = 0; ; row++) {
    let column = 0;
    for (let i = 0; i < tiles.length; i++) {
      const t = tiles[i];
      if (t.top >= row + height || t.bottom <= row) continue;
      if (t.left >= column + width) break;
      column = Math.max(column, t.right);
    }
    if (column + width <= columns) return { column: column, row: row };
  }
}

// Check the entire group before changing any saved coordinates.
function moveTiles(model, index, grouping, column, row) {
  const tiles = places(model);
  const tile = tiles[index];
  const dx = column - tile.left;
  const dy = row - tile.top;
  const isMoving = t => t === tile || (grouping && t.top >= tile.bottom &&
                                       t.left >= tile.left && t.left < tile.right);
  const moving = tiles.filter(isMoving);
  const still = tiles.filter(t => !isMoving(t));
  for (let i = 0; i < moving.length; i++) {
    const left = moving[i].left + dx, right = moving[i].right + dx;
    const top = moving[i].top + dy, bottom = moving[i].bottom + dy;
    if (left < 0 || top < 0 || right <= left || bottom <= top) return false;
    for (let j = 0; j < still.length; j++) {
      const t = still[j];
      if (left < t.right && t.left < right && top < t.bottom && t.top < bottom) return false;
    }
  }
  for (const t of moving)
    model.set(t.index, { column: t.left + dx, row: t.top + dy });
  return true;
}

function readingOrder(a, b) {
  return a.row - b.row || a.column - b.column;
}

function localArgument(url) {
  const path = decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
  return "'" + path.replace(/'/g, "'\\''") + "'";
}
