# SPDX-License-Identifier: LGPL-2.1-or-later
# Prints {storage id: untranslated Name} for every installed .desktop file,
# so search can match apps by their English name too.

import json
import os

dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
dirs.insert(0, os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")))

names = {}
for base in reversed(dirs):  # earlier dirs win, so they are read last
    root = os.path.join(base, "applications")
    for folder, _, files in os.walk(root):
        for file in files:
            if not file.endswith(".desktop"):
                continue
            path = os.path.join(folder, file)
            storage_id = os.path.relpath(path, root).replace("/", "-")
            try:
                with open(path, encoding="utf-8", errors="replace") as f:
                    in_entry = False
                    for line in f:
                        line = line.strip()
                        if line.startswith("["):
                            in_entry = line == "[Desktop Entry]"
                        elif in_entry and line.startswith("Name="):
                            names[storage_id] = line[5:]
                            break
            except OSError:
                pass
print(json.dumps(names))
