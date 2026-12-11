# SPDX-License-Identifier: LGPL-2.1-or-later
# Prints what search needs from the installed .desktop files, as JSON:
#   apps:     {storage id: [English name, generic name, comment, keywords, icon file]}
#   settings: [[storage id, name, English name, icon file, command]]
#   icons:    {icon name: icon file}, for the apps' icon names, which tiles
#             use, and for the icon names given as arguments, which the menu's
#             own buttons use
#   shrink:   [[icon file, small copy]], the app icons to shrink, see small_copy
# The menu's own app list decides which apps exist; this only adds the
# texts it lacks. Settings pages are the kcm_*.desktop files.
# Icon files are resolved here, following the icon theme spec, so the menu
# can load them off its main thread: Kirigami.Icon rasterizes on it, which
# made the first letter of a search lag.

import configparser
import hashlib
import json
import struct
import sys
import os

ICON_SIZE = 48
SMALL_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "tiledstart", "icons")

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

def icon_theme():
    home = os.path.expanduser("~/.config")
    for path in [f"{home}/kdeglobals", f"{home}/kdedefaults/kdeglobals", "/etc/xdg/kdeglobals"]:
        config = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            config.read(path, encoding="utf-8")
        except configparser.Error:
            continue
        if config.has_option("Icons", "Theme"):
            return config.get("Icons", "Theme")
    return "breeze"


icon_bases = [os.path.join(base, "icons") for base in dirs] + [os.path.expanduser("~/.icons")]


def theme_dirs(theme, seen):
    # (size, scalable, folder) for every folder of the theme, then of the
    # themes it inherits.
    if theme in seen:
        return []
    seen.add(theme)
    index = configparser.ConfigParser(interpolation=None, strict=False)
    roots = [os.path.join(base, theme) for base in icon_bases if os.path.isdir(os.path.join(base, theme))]
    for root in roots:
        try:
            index.read(os.path.join(root, "index.theme"), encoding="utf-8")
        except configparser.Error:
            pass
    if not index.has_section("Icon Theme"):
        return []
    found = []
    for sub in index.get("Icon Theme", "Directories", fallback="").split(","):
        sub = sub.strip()
        if not sub or not index.has_section(sub) or index.getint(sub, "Scale", fallback=1) != 1:
            continue
        size = index.getint(sub, "Size", fallback=0)
        scalable = index.get(sub, "Type", fallback="Threshold") == "Scalable"
        for root in roots:
            folder = os.path.join(root, sub)
            if os.path.isdir(folder):
                found.append((size, scalable, folder))
    # Exact size first, then scalable, then larger, then smaller.
    found.sort(key=lambda d: (d[0] != ICON_SIZE, not d[1], d[0] < ICON_SIZE, abs(d[0] - ICON_SIZE)))
    for parent in index.get("Icon Theme", "Inherits", fallback="").split(","):
        if parent.strip():
            found += theme_dirs(parent.strip(), seen)
    return found


icon_folders = []
for theme in [icon_theme(), "hicolor"]:
    for _, _, folder in theme_dirs(theme, set()):
        if folder not in icon_folders:
            icon_folders.append(folder)
icon_folders.append("/usr/share/pixmaps")
icon_files = {}  # name -> path, first folder wins
for folder in icon_folders:
    try:
        names = os.listdir(folder)
    except OSError:
        continue
    for file in names:
        name, ext = os.path.splitext(file)
        if ext in (".svg", ".svgz", ".png", ".xpm") and name not in icon_files:
            icon_files[name] = os.path.join(folder, file)


def icon_file(icon):
    # An absolute Icon= can name any file, such as a program.
    if os.path.isabs(icon):
        is_image = icon.lower().endswith((".svg", ".svgz", ".png", ".xpm", ".jpg", ".jpeg", ".ico"))
        return icon if is_image and os.path.exists(icon) else ""
    return icon_files.get(icon, "")


# Some apps ship their icon only as a PNG of 512 or 1024 px. Decoding one,
# even for a 36 px row, takes up to 12 ms, and on Qt's image thread it left
# about 1 MB per icon stranded in that thread's malloc arena. The app list
# and search use a 64 px copy instead, which the menu makes once
# (CompactRepresentation.qml) from the files listed under "shrink".
shrink = []


def small_copy(icon):
    if not icon.endswith(".png"):
        return icon
    try:
        with open(icon, "rb") as f:
            header = f.read(24)
        stamp = os.stat(icon).st_mtime_ns
    except OSError:
        return icon
    width = struct.unpack(">I", header[16:20])[0] if header[12:16] == b"IHDR" else 0
    if width <= 256:
        return icon
    small = os.path.join(SMALL_DIR, hashlib.sha1(f"{icon} {stamp}".encode()).hexdigest() + ".png")
    if os.path.exists(small):
        return small
    os.makedirs(SMALL_DIR, exist_ok=True)
    shrink.append([icon, small])
    return icon


# For apps whose icon names no file: Kirigami.Icon would search the whole
# theme on disk for it while the result row is laid out.
generic_icon = icon_file("application-x-executable")
apps = {}
settings = []
icons = {}
for storage_id, path in sorted(entries.items()):
    try:
        entry = read_entry(path)
    except OSError:
        continue
    keywords = " ".join([localized(entry, "Keywords"), entry.get("Keywords", "")]).replace(";", " ")
    icon = icon_file(entry.get("Icon", ""))
    if icon:
        icons[entry["Icon"]] = icon
    else:
        icon = generic_icon
    icon = small_copy(icon)
    apps[storage_id] = [entry.get("Name", ""), localized(entry, "GenericName"), localized(entry, "Comment"), keywords, icon]
    if storage_id.startswith("kcm_") and entry.get("Exec", "").startswith("systemsettings "):
        settings.append([storage_id, localized(entry, "Name"), entry.get("Name", ""), icon, entry["Exec"]])

for name in sys.argv[1:]:
    icons[name] = icon_file(name) or generic_icon

print(json.dumps({"apps": apps, "settings": settings, "icons": icons, "shrink": shrink}))
