# SPDX-License-Identifier: LGPL-2.1-or-later


def validate(metadata):
    if not isinstance(metadata, dict):
        raise ValueError("expected an object")
    for key in ("name", "plugin", "main"):
        if not isinstance(metadata.get(key), str) or not metadata[key]:
            raise ValueError(f"invalid {key}")
    if not isinstance(metadata.setdefault("defaults", {}), dict):
        raise ValueError("invalid defaults")
    for key in ("preferredWidth", "preferredHeight"):
        size = metadata.setdefault(key, 2)
        if type(size) is not int or size < 1:
            raise ValueError(f"invalid {key}")
