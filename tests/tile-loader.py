import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

components = Path(__file__).resolve().parents[1] / "package/contents/ui/Components"
with tempfile.TemporaryDirectory() as home:
    store = Path(home) / ".local/share/tiledscreen/tiles"
    for index, content in enumerate(["[]", "{", '{"plugin":[]}']):
        folder = store / str(index)
        folder.mkdir(parents=True)
        (folder / "tile.json").write_text(content)
    result = subprocess.check_output(
        [sys.executable, components / "scripts/tileLoader.py", components / "Tile/builtin"],
        env=dict(os.environ, HOME=home),
    )
    tiles = json.loads(result)
    assert sum("error" in tile for tile in tiles) == 3
    assert any(tile.get("plugin") == "clock" for tile in tiles)
