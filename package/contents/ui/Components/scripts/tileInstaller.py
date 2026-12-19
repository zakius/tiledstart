# SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
# SPDX-License-Identifier: LGPL-2.1-or-later

import zipfile
import sys
import os
import json
from tileMetadata import validate

if (len(sys.argv) != 2):
    print("ZipFile location required.")
    exit()

data = {}

def get_tile_path(path):
    return os.getenv("HOME", ".")+"/.local/share/tiledscreen/tiles/"+path

def mkdir(path):
    try:
        os.mkdir(path)
    except FileExistsError:
        return

with zipfile.ZipFile(sys.argv[1]) as package:
    try:
        name = "metadata.json" if "metadata.json" in package.namelist() else "tile.json"
        data = json.loads(package.read(name))
        validate(data)
    except (KeyError, ValueError, RecursionError) as exc:
        print(f"Invalid tile archive: {exc}")
        sys.exit(1)
    tileroot = get_tile_path(data['plugin'])
    mkdir(tileroot)
    package.extractall(tileroot)


