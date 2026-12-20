# SPDX-License-Identifier: LGPL-2.1-or-later
# Usage: background.py IMAGE SCREEN WIDTH HEIGHT BLUR DARK
# Prints, as JSON, which image the menu's background shows and where its
# blurred copy is cached:
#   source: the image file, "" if there is none
#   mtime:  when that file last changed
#   cache:  the blurred copy, in ~/.cache/tiledstart/, "" if BLUR is 0: the menu
#           then shows the source itself
#   cached: whether that copy exists already; if not, the menu makes it
# IMAGE is the chosen file (a path or file:// URL), or "" for the desktop
# wallpaper of the Plasma screen SCREEN. The cache key holds the file's path,
# size and mtime, and the blur settings, so the blur runs again only when one
# of them changes.
# DARK is 1 when the color scheme is dark, so wallpaper packages show their
# dark variant, as on the desktop.

import glob
import hashlib
import json
import os
import re
import sys
import urllib.parse

KEEP = 4  # cached copies kept: one per screen and blur setting in use

image, screen, width, height, blur, dark = sys.argv[1:7]
width, height = int(width), int(height)

config_home = os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config"))
cache_dir = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "tiledstart")
data_dirs = [os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share"))]
data_dirs += os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")


def read_kconfig(path):
    """{(group, group, ...): {key: value}} of a KConfig file."""
    groups = {}
    current = None
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.strip()
                if line.startswith("["):
                    current = groups.setdefault(tuple(re.findall(r"\[([^\]]*)\]", line)), {})
                elif current is not None and "=" in line and not line.startswith("#"):
                    key, value = line.split("=", 1)
                    key = key.strip()
                    if key.endswith("[$e]"):
                        key, value = key[:-4], os.path.expandvars(value)
                    value = value.replace("\\s", " ").replace("\\\\", "\\")
                    current[key] = value.strip()
    except OSError:
        pass
    return groups


def wallpaper():
    """The Image of the desktop on SCREEN in the current activity."""
    config = read_kconfig(os.path.join(config_home, "plasma-org.kde.plasma.desktop-appletsrc"))
    activity = read_kconfig(os.path.join(config_home, "kactivitymanagerdrc")).get(("main",), {}).get("currentActivity", "")
    best, best_score = None, -1
    for group, entries in config.items():
        if len(group) != 2 or group[0] != "Containments":
            continue
        if entries.get("plugin") not in ("org.kde.desktopcontainment", "org.kde.plasma.folder"):
            continue
        score = 2 * (entries.get("lastScreen") == screen) + (entries.get("activityId") == activity)
        if score > best_score:
            best, best_score = group, score
    if best is None:
        return ""
    plugin = config[best].get("wallpaperplugin", "org.kde.image")
    if plugin != "org.kde.image":
        print(f"background.py: wallpaper plugin {plugin} is not a single image", file=sys.stderr)
        return ""
    # Unset, the image wallpaper shows Plasma's default, Next.
    return config.get(best + ("Wallpaper", "org.kde.image", "General"), {}).get("Image") or "Next"


def package_image(path):
    """The image a wallpaper package shows on a WIDTH x HEIGHT screen, picked
    as Plasma picks it: closest aspect ratio, then least scaling, scaling up
    penalized."""
    best, best_distance = "", None
    folder = os.path.join(path, "contents", "images")
    if dark == "1" and os.path.isdir(folder + "_dark"):
        folder += "_dark"
    for file in glob.glob(os.path.join(folder, "*")):
        match = re.match(r"(\d+)x(\d+)\.", os.path.basename(file))
        if not match:
            continue
        w, h = int(match[1]), int(match[2])
        delta = w - width if w >= width else (width - w) * 2
        distance = abs(w / h - width / height) * 25000 + delta
        if best_distance is None or distance < best_distance:
            best, best_distance = file, distance
    return best


def resolve(value):
    """A file path from an Image value: a URL, a path, a package folder or a
    package name."""
    if value.startswith("file://"):
        value = urllib.parse.unquote(value[len("file://"):])
    if value and not value.startswith("/"):
        for base in data_dirs:
            if os.path.isdir(os.path.join(base, "wallpapers", value)):
                value = os.path.join(base, "wallpapers", value)
                break
    if os.path.isdir(value):
        return package_image(value)
    return value if os.path.isfile(value) else ""


source = resolve(image or wallpaper())
result = {"source": source, "mtime": 0, "cache": "", "cached": False}
if source:
    stat = os.stat(source)
    result["mtime"] = stat.st_mtime_ns // 1_000_000  # ns would overflow a JS number
if source and int(blur) > 0:
    key = f"{source}|{stat.st_size}|{stat.st_mtime_ns}|{blur}|{width}x{height}"
    os.makedirs(cache_dir, exist_ok=True)
    cache = os.path.join(cache_dir, "background-" + hashlib.sha1(key.encode()).hexdigest()[:16] + ".png")
    result["cache"] = cache
    if os.path.exists(cache):
        os.utime(cache)  # marks it as in use, for the cleanup below
        result["cached"] = True
    copies = sorted(glob.glob(os.path.join(cache_dir, "background-*.png")), key=os.path.getmtime, reverse=True)
    for old in copies[KEEP:]:
        if old != cache:
            os.remove(old)
print(json.dumps(result))
