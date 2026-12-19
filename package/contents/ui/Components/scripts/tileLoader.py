# Modified by zakius for Tiled Start, 2026-12-11.
# SPDX-FileCopyrightText: 2024 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
# SPDX-License-Identifier: LGPL-2.1-or-later


import os as os
import sys as sys
import json as json
from tileMetadata import validate

def error(error):
    print(json.dumps({'error': error}, indent=4))

def mkdir(path):
    try:
        os.mkdir(os.getenv("HOME", ".")+path)
    except FileExistsError:
        return

def extractpath(loc):
    return loc.path

def installedtiles():
    path = os.getenv("HOME", ".")+"/.local/share/tiledscreen/tiles"
    locs = []
    try:
        locs = map(extractpath,os.scandir(path))
    except FileNotFoundError:
        mkdir("/.local")
        mkdir("/.local/share")
        mkdir("/.local/share/tiledscreen")
        mkdir("/.local/share/tiledscreen/tiles")
    return locs


def gettiles():
    folders = []
    folders += map(extractpath,os.scandir(sys.argv[1]))
    folders += installedtiles()
    tiles = []
    # Builtin folders come first. A tile installed in the shared store with
    # the same plugin id as a builtin one (the calendar tile, from the
    # upstream widgets) is skipped, so it isn't listed twice.
    seen = set()
    for folder in folders:
        direct = {}
        try:
            direct = os.scandir(folder)
        except:
            continue
        for entry in direct:
            if (entry.name == "metadata.json" or entry.name == "tile.json"):
                try:
                    with open(entry.path, encoding="utf-8") as metafile:
                        metadata = json.load(metafile)
                    validate(metadata)
                except (OSError, ValueError, RecursionError) as exc:
                    tiles.append({"error": f"{entry.path}: {exc}"})
                    continue
                if metadata.get('plugin') in seen:
                    continue
                seen.add(metadata.get('plugin'))
                metadata['path'] = folder
                tiles.append(metadata)
    print(json.dumps(tiles))

gettiles()
