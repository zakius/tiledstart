# SPDX-License-Identifier: LGPL-2.1-or-later
# Prints what search needs from the installed .desktop files, as JSON:
#   apps:     {storage id: [English name, generic name, comment, keywords]}
#   settings: [[storage id, name, English name, icon, command]]
# The menu's own app list decides which apps exist; this only adds the
# texts it lacks. Settings pages are the kcm_*.desktop files.

import json
import os

dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
dirs.insert(0, os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")))

lang = os.environ.get("LANGUAGE", "").split(":")[0] or os.environ.get("LC_MESSAGES") or os.environ.get("LANG", "")
lang = lang.split(".")[0].split("@")[0]
locales = [lang, lang.split("_")[0]] if lang else []


def read_entry(path):
    entry = {}
    with open(path, encoding="utf-8", errors="replace") as f:
        in_entry = False
        for line in f:
            line = line.strip()
            if line.startswith("["):
                if in_entry:
                    break
                in_entry = line == "[Desktop Entry]"
            elif in_entry and "=" in line:
                key, value = line.split("=", 1)
                entry[key.strip()] = value.strip()
    return entry


def localized(entry, key):
    for locale in locales:
        if f"{key}[{locale}]" in entry:
            return entry[f"{key}[{locale}]"]
    return entry.get(key, "")


entries = {}
for base in reversed(dirs):  # earlier dirs win, so they are read last
    root = os.path.join(base, "applications")
    for folder, _, files in os.walk(root):
        for file in files:
            if file.endswith(".desktop"):
                path = os.path.join(folder, file)
                entries[os.path.relpath(path, root).replace("/", "-")] = path

apps = {}
settings = []
for storage_id, path in sorted(entries.items()):
    try:
        entry = read_entry(path)
    except OSError:
        continue
    keywords = " ".join([localized(entry, "Keywords"), entry.get("Keywords", "")]).replace(";", " ")
    apps[storage_id] = [entry.get("Name", ""), localized(entry, "GenericName"), localized(entry, "Comment"), keywords]
    if storage_id.startswith("kcm_") and entry.get("Exec", "").startswith("systemsettings "):
        settings.append([storage_id, localized(entry, "Name"), entry.get("Name", ""), entry.get("Icon", ""), entry["Exec"]])

print(json.dumps({"apps": apps, "settings": settings}))
