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
        [sys.executable, "-B", components / "scripts/tileLoader.py", components / "Tile/builtin"],
        env=dict(os.environ, HOME=home),
    )
    tiles = json.loads(result)
    assert sum("error" in tile for tile in tiles) == 3
    assert any(tile.get("plugin") == "clock" for tile in tiles)

    import zipfile
    archive = Path(home) / "Jack's #1.tile.zip"
    for width in ["2", 2]:
        with zipfile.ZipFile(archive, "w") as package:
            package.writestr("tile.json", json.dumps(dict(
                plugin="sample", name="Sample", main="Tile.qml", preferredWidth=width)))
        result = subprocess.run(
            [sys.executable, "-B", components / "scripts/tileInstaller.py", archive],
            env=dict(os.environ, HOME=home), capture_output=True,
        )
        assert (result.returncode == 0) == (width == 2)
        assert (store / "sample/tile.json").exists() == (width == 2)
