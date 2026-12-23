# SPDX-FileCopyrightText: 2025 Kavinu Nethsara <kavinunethsarakoswattage@gmail.com>
# SPDX-License-Identifier: LGPL-2.1-or-later

import json
import os
import sys
import zipfile
from tileMetadata import validate

with zipfile.ZipFile(sys.argv[1]) as package:
    try:
        name = "metadata.json" if "metadata.json" in package.namelist() else "tile.json"
        data = json.loads(package.read(name))
        validate(data)
    except (KeyError, ValueError, RecursionError) as exc:
        print(f"Invalid tile archive: {exc}")
        sys.exit(1)
    package.extractall(os.path.expanduser("~/.local/share/tiledscreen/tiles/" + data["plugin"]))
