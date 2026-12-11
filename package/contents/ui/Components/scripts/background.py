# SPDX-License-Identifier: LGPL-2.1-or-later
# Usage: background.py IMAGE WIDTH HEIGHT BLUR
# Prints, as JSON, which image the menu's background shows and where its
# blurred copy is cached:
#   source: the image file, "" if there is none
#   cache:  the blurred copy, in ~/.cache/tiledstart/
#   cached: whether that copy exists already; if not, the menu makes it
# IMAGE is the chosen file (a path or file:// URL). The cache key holds the
# file's path, size and mtime, and the blur settings, so the blur runs again
# only when one of them changes.

import glob
import hashlib
import json
import os
import sys
import urllib.parse

KEEP = 4  # cached copies kept: one per screen and blur setting in use

image, width, height, blur = sys.argv[1:5]
width, height = int(width), int(height)

cache_dir = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "tiledstart")


def resolve(value):
    """A file path from an Image value: a URL or a path."""
    if value.startswith("file://"):
        value = urllib.parse.unquote(value[len("file://"):])
    return value if os.path.isfile(value) else ""


source = resolve(image)
result = {"source": source, "cache": "", "cached": False}
if source:
    stat = os.stat(source)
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
