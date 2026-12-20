// Modified by zakius for Tiled Start, 2026-12-11.
// This keeps track of the tile config and automatically updates the model
class TileData {
  constructor(root, defaults) {
    this.root = root;
    this.model = root.model;
    this.tileDefaults = defaults;
    this.metadata = JSON.parse(this.model.metadata);

    const dataObj = Object.entries(defaults);

    dataObj.forEach(([key, _value]) => {
      this.__defineGetter__(key, () =>
        this.metadata.hasOwnProperty(key) ? this.metadata[key] : defaults[key],
      );

      this.__defineSetter__(key, (val) => {
        this.metadata[key] = val;
        this.model.metadata = JSON.stringify(this.metadata);
        this.setChange();
      });
    });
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
    this.root.config = new TileData(this.root, this.tileDefaults);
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

// Check the entire group before changing any saved coordinates.
function moveTiles(model, index, grouping, column, row) {
  const tile = model.get(index);
  const dx = column - tile.column;
  const dy = row - tile.row;
  const moving = new Set([index]);
  if (grouping) {
    for (let i = 0; i < model.count; i++) {
      const t = model.get(i);
      if (t.row >= tile.row + tile.tileHeight &&
          t.column >= tile.column && t.column < tile.column + tile.tileWidth)
        moving.add(i);
    }
  }
  for (const i of moving) {
    const t = model.get(i);
    if (!fits(model, t.column + dx, t.row + dy, t.tileWidth, t.tileHeight, moving))
      return false;
  }
  for (const i of moving) {
    const t = model.get(i);
    model.set(i, { column: t.column + dx, row: t.row + dy });
  }
  return true;
}

function readingOrder(a, b) {
  return a.row - b.row || a.column - b.column;
}

function localArgument(url) {
  const path = decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
  return "'" + path.replace(/'/g, "'\\''") + "'";
}
