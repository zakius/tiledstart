# SPDX-License-Identifier: LGPL-2.1-or-later
# Prints what search needs from the installed .desktop files, as JSON:
#   apps:     {storage id: [English name, other texts, icon file]}, without
#             hidden entries. The other texts are the generic name, comment and
#             keywords, each between line breaks.
#   settings: [[name, folded name, English name, icon file, command]]
#   icons:    {icon name: icon file}, for the apps' icon names, which tiles
#             use, and for the icon names given as arguments, which the menu's
#             own buttons use
#   shrink:   [[icon file, small copy]], app icons to copy small, see small_copy
#   digest:   the same for as long as apps, settings and shrink are
# The menu's own app list decides which apps exist; this only adds the
# texts it lacks. Settings pages are the kcm_*.desktop files.
# Icon files are resolved here, following the icon theme spec, so the menu
# can load them off its main thread: Kirigami.Icon rasterizes on it, which
# made the first letter of a search lag.

import json
import os
import sys

ICON_SIZE = 48
SMALL_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "tiledstart", "icons")

dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
dirs.insert(0, os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")))

lang = os.environ.get("LANGUAGE", "").split(":")[0] or os.environ.get("LC_MESSAGES") or os.environ.get("LANG", "")
lang = lang.split(".")[0].split("@")[0]
locales = [lang, lang.split("_")[0]] if lang else []


# The last output is kept with a stamp of every file and folder it came from,
# and printed again while all of them are unchanged. It also depends on the
# arguments and on the environment, which make up the key.
CACHE_FILE = os.path.join(os.path.dirname(SMALL_DIR), "search-index")
cache_key = [sys.argv, dirs, locales, os.path.expanduser("~")]
stamps = {}


# None for a missing file. Image-based systems set every mtime to 0 and package
# managers can keep the old one, so the change time and inode count too.
def stamp(path):
    try:
        info = os.stat(path)
        stamps[path] = [info.st_mtime_ns, info.st_ctime_ns, info.st_ino]
    except OSError:
        stamps[path] = None
    return stamps[path]


def cached_output():
    try:
        with open(CACHE_FILE, encoding="utf-8") as f:
            key, cached_stamps = json.loads(f.readline())
            output = f.read()
    except (OSError, ValueError):
        return ""
    if key == cache_key and all(stamp(path) == old for path, old in cached_stamps.items()):
        return output
    return ""


os.makedirs(SMALL_DIR, exist_ok=True)
output = cached_output()
if output:
    print(output)
    sys.exit()

# Only a full run needs these.
import hashlib
import unicodedata

# Every path is stamped before it is read, so that a change made meanwhile
# shows in the next run.
stamps.clear()
stamp(__file__)

wanted_keys = {"Name", "GenericName", "Comment", "Keywords", "Icon", "Exec", "NoDisplay", "Hidden"}
for key in ["Name", "GenericName", "Comment", "Keywords"]:
    wanted_keys.update(f"{key}[{locale}]" for locale in locales)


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
            elif in_entry:
                key, _, value = line.partition("=")
                key = key.strip()
                if key in wanted_keys:
                    entry[key] = value.strip()
    return entry


def localized(entry, key):
    for locale in locales:
        if f"{key}[{locale}]" in entry:
            return entry[f"{key}[{locale}]"]
    return entry.get(key, "")


# As fold() in match.js.
def fold(text):
    text = text.lower()
    if text.isascii():
        return text
    return "".join(c for c in unicodedata.normalize("NFD", text) if not "\u0300" <= c <= "\u036f").replace("ł", "l")


paths = {}
for base in reversed(dirs):  # earlier dirs win, so they are read last
    root = os.path.join(base, "applications")
    stamp(root)
    for folder, subfolders, files in os.walk(root):
        for subfolder in subfolders:
            stamp(os.path.join(folder, subfolder))
        for file in files:
            if file.endswith(".desktop"):
                path = os.path.join(folder, file)
                paths[os.path.relpath(path, root).replace("/", "-")] = path

# Settings pages are all marked hidden.
entries = {}
for storage_id, path in sorted(paths.items()):
    stamp(path)
    try:
        entry = read_entry(path)
    except OSError:
        continue
    entry["hidden"] = "true" in (entry.get("NoDisplay"), entry.get("Hidden"))
    if not entry["hidden"] or storage_id.startswith("kcm_"):
        entries[storage_id] = entry


# Adds the file's keys to {section: {key: value}}. configparser took half of a
# full run, as icon themes list hundreds of folders.
def read_ini(path, sections):
    stamp(path)
    try:
        f = open(path, encoding="utf-8", errors="replace")
    except OSError:
        return
    with f:
        section = {}
        for line in f:
            line = line.strip()
            if line.startswith("["):
                section = sections.setdefault(line[1:].partition("]")[0], {})
            elif not line.startswith("#"):
                key, _, value = line.partition("=")
                section[key.strip()] = value.strip()


def icon_theme():
    home = os.path.expanduser("~/.config")
    for path in [f"{home}/kdeglobals", f"{home}/kdedefaults/kdeglobals", "/etc/xdg/kdeglobals"]:
        config = {}
        read_ini(path, config)
        theme = config.get("Icons", {}).get("Theme")
        if theme:
            return theme
    return "breeze"


icon_bases = [os.path.join(base, "icons") for base in dirs] + [os.path.expanduser("~/.icons")]


def theme_dirs(theme, seen):
    # (size, scalable, folder) for every folder of the theme, then of the
    # themes it inherits.
    if theme in seen:
        return []
    seen.add(theme)
    index = {}
    roots = [os.path.join(base, theme) for base in icon_bases if stamp(os.path.join(base, theme))]
    for root in roots:
        read_ini(os.path.join(root, "index.theme"), index)
    if "Icon Theme" not in index:
        return []
    found = []
    for sub in index["Icon Theme"].get("Directories", "").split(","):
        sub = sub.strip()
        if sub not in index or int(index[sub].get("Scale", 1)) != 1:
            continue
        size = int(index[sub].get("Size", 0))
        scalable = index[sub].get("Type") == "Scalable"
        for root in roots:
            folder = os.path.join(root, sub)
            if stamp(folder):
                found.append((size, scalable, folder))
    # Exact size first, then scalable, then larger, then smaller.
    found.sort(key=lambda d: (d[0] != ICON_SIZE, not d[1], d[0] < ICON_SIZE, abs(d[0] - ICON_SIZE)))
    for parent in index["Icon Theme"].get("Inherits", "").split(","):
        if parent.strip():
            found += theme_dirs(parent.strip(), seen)
    return found


seen_themes = set()
icon_folders = {}  # used as an ordered set
for theme in [icon_theme(), "hicolor"]:
    for _, _, folder in theme_dirs(theme, seen_themes):
        icon_folders[folder] = True
icon_folders["/usr/share/pixmaps"] = True
stamp("/usr/share/pixmaps")

# For apps whose icon names no file: Kirigami.Icon would search the whole
# theme on disk for it while the result row is laid out.
GENERIC_ICON = "application-x-executable"
missing = {entry.get("Icon", "") for entry in entries.values()} | {GENERIC_ICON, *sys.argv[1:]}
missing = {icon for icon in missing if icon and not os.path.isabs(icon)}
icon_files = {}  # name -> path, first folder wins
for folder in icon_folders:
    if not missing:
        break
    try:
        files = os.listdir(folder)
    except OSError:
        continue
    for file in files:
        name, _, ext = file.rpartition(".")
        if name in missing and ext in ("svg", "svgz", "png", "xpm"):
            icon_files[name] = os.path.join(folder, file)
            missing.remove(name)


def icon_file(icon):
    # An absolute Icon= can name any file, such as a program.
    if os.path.isabs(icon):
        is_image = icon.lower().endswith((".svg", ".svgz", ".png", ".xpm", ".jpg", ".jpeg", ".ico"))
        return icon if is_image and stamp(icon) else ""
    return icon_files.get(icon, "")


# The app list and search show app icons from row-sized PNG copies, which the
# menu makes once (CompactRepresentation.qml) from the files listed under
# "shrink". Each open used to decode every app icon again: SVGs, and PNGs
# of up to 1024 px that took 12 ms each. On Qt's image thread that also
# left freed memory stranded in its malloc arena. Small PNGs get copies
# too, so that no icon is scaled when it loads.
shrink = []
small_copies = {}  # what small_copy returned, as many entries share an icon


def small_copy(icon):
    if icon not in small_copies:
        small_copies[icon] = find_small_copy(icon)
    return small_copies[icon]


def find_small_copy(icon):
    icon_stamp = stamp(icon)
    if not icon_stamp:
        return icon
    small = os.path.join(SMALL_DIR, hashlib.sha1(f"{icon} {icon_stamp[0]} row-size".encode()).hexdigest() + ".png")
    # Stamped also while missing: once the menu has made it, the next run
    # is a full one and hands it out.
    if stamp(small):
        return small
    shrink.append([icon, small])
    return icon


generic_icon = icon_file(GENERIC_ICON)
apps = {}
settings = []
icons = {}
for storage_id, entry in entries.items():
    english = fold(entry.get("Name", ""))
    icon = icon_file(entry.get("Icon", ""))
    if icon:
        icons[entry["Icon"]] = icon
    else:
        icon = generic_icon
    icon = small_copy(icon)
    if not entry["hidden"]:
        texts = [localized(entry, "GenericName"), localized(entry, "Comment")]
        texts += [text.replace(";", " ").strip() for text in (localized(entry, "Keywords"), entry.get("Keywords", ""))]
        texts = dict.fromkeys(fold(text) for text in texts if text)  # without duplicates, in order
        apps[storage_id] = [english, "\n".join(["", *texts, ""]), icon]
    if storage_id.startswith("kcm_") and entry.get("Exec", "").startswith("systemsettings "):
        name = localized(entry, "Name")
        settings.append([name, fold(name), english, icon, entry["Exec"]])

# As Kicker sorts the app list: search shows equal matches in this order.
settings.sort(key=lambda page: page[1])

for name in sys.argv[1:]:
    icons[name] = icon_file(name)

digest = hashlib.sha1(json.dumps([apps, settings, shrink]).encode()).hexdigest()
output = json.dumps({"apps": apps, "settings": settings, "icons": icons, "shrink": shrink, "digest": digest})
print(output)
# Moved into place whole, as another panel's menu can run this too.
temporary = f"{CACHE_FILE}.{os.getpid()}"
with open(temporary, "w", encoding="utf-8") as f:
    f.write(json.dumps([cache_key, stamps]) + "\n" + output)
os.replace(temporary, CACHE_FILE)
