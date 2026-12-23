# Modified by zakius for Tiled Start, 2026-12-11.
# SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
# SPDX-License-Identifier: LGPL-2.1-or-later

import json
import os
import sys
from tileMetadata import validate

BUILTIN = sys.argv[1]
INSTALLED = os.path.expanduser("~/.local/share/tiledscreen/tiles")

# The builtin tiles share one file, an object by folder name.
with open(os.path.join(BUILTIN, "tiles.json"), encoding="utf-8") as metafile:
    tiles = [{**metadata, "path": os.path.join(BUILTIN, folder)} for folder, metadata in json.load(metafile).items()]

# A tile installed in the shared store with the same plugin id as a builtin
# one (the calendar tile, from the upstream widgets) is skipped, so it isn't
# listed twice.
seen = {tile["plugin"] for tile in tiles}
os.makedirs(INSTALLED, exist_ok=True)
for folder in os.scandir(INSTALLED):
    for name in ("metadata.json", "tile.json"):
        path = os.path.join(folder.path, name)
        if not os.path.exists(path):
            continue
        try:
            with open(path, encoding="utf-8") as metafile:
                metadata = json.load(metafile)
            validate(metadata)
        except (OSError, ValueError, RecursionError) as exc:
            tiles.append({"error": f"{path}: {exc}"})
            continue
        if metadata["plugin"] not in seen:
            seen.add(metadata["plugin"])
            tiles.append({**metadata, "path": folder.path})
print(json.dumps(tiles))
