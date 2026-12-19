// Modified by zakius for Tiled Start, 2026-12-11.
// This keeps track of the tile config and automatically updates the model
class TileData {
  constructor(root, defaults) {
    this.root = root;
    this.model = root.model;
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
    this.model.tileHeight = value;
    this.root.controller.updateGrid();
    this.setChange();
  }

  get width() {
    return this.model.tileWidth;
  }

  set width(value) {
    this.model.tileWidth = value;
    this.root.controller.updateGrid();
    this.setChange();
  }

  setChange() {
    this.root.configChanged();
    this.root.tileData = this.metadata;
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
