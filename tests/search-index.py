import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

script = Path(__file__).resolve().parents[1] / "package/contents/ui/Components/scripts/searchIndex.py"
with tempfile.TemporaryDirectory() as folder:
    home = Path(folder)
    user, system = home / "user", home / "system"
    icons = system / "icons/hicolor/48x48/apps"
    for path in [user / "applications", system / "applications", icons]:
        path.mkdir(parents=True)
    (system / "icons/hicolor/index.theme").write_text(
        "[Icon Theme]\nDirectories=48x48/apps,scalable/apps\n"
        "[48x48/apps]\nSize=48\n[scalable/apps]\nSize=64\nType=Scalable\n")
    for name in ["shared", "application-x-executable", "extra"]:
        (icons / f"{name}.png").touch()

    def write(base, name, text):
        (base / "applications" / f"{name}.desktop").write_text(f"[Desktop Entry]\n{text}\n[Other]\nName=No\n")

    def index(*names):
        return json.loads(subprocess.check_output([sys.executable, "-B", script, *names], env={
            "HOME": str(home), "LANG": "pl_PL.UTF-8", "XDG_CACHE_HOME": str(home / "cache"),
            "XDG_DATA_HOME": str(user), "XDG_DATA_DIRS": str(system)}))

    write(system, "a", "Name=A\nComment=Text\nComment[de]=Falsch\nComment[pl]=Opis\nKeywords=x;y;\nIcon=shared")
    write(system, "b", "Name=B\nGenericName=ŁĄCZ Świętą\nIcon=shared")
    write(system, "unknown", "Name=U\nIcon=late")
    write(system, "hidden", "Name=H\nNoDisplay=true")
    write(system, "removed", "Name=R")
    write(user, "removed", "Hidden=true")
    write(system, "kcm_x", "Name=X\nName[pl]=Iks\nNoDisplay=true\nExec=systemsettings kcm_x\nIcon=shared")
    shared, generic = str(icons / "shared.png"), str(icons / "application-x-executable.png")

    first = index("extra", "none")
    assert set(first["apps"]) == {"a.desktop", "b.desktop", "unknown.desktop", "kcm_x.desktop"}
    assert first["apps"]["a.desktop"] == ["a", "\nopis\nx y\n", shared]
    assert first["apps"]["b.desktop"][:2] == ["b", "\nlacz swieta\n"]
    assert first["apps"]["unknown.desktop"][2] == generic
    assert first["settings"] == [["Iks", "iks", "x", shared, "systemsettings kcm_x"]]
    assert first["icons"] == {"shared": shared, "extra": str(icons / "extra.png"), "none": ""}
    assert sorted(pair[0] for pair in first["shrink"]) == [generic, shared]

    # The second run prints the kept output: a marker put in it shows up.
    cache = home / "cache/tiledstart/search-index"
    cache.write_text(cache.read_text().replace("opis", "kept"))
    assert index("extra", "none")["apps"]["a.desktop"][1] == "\nkept\nx y\n"
    other = index("extra")
    assert other["apps"]["a.desktop"][1] == "\nopis\nx y\n"
    # Only the icons differ, so the menu keeps its lists.
    assert other["icons"] != first["icons"] and other["digest"] == first["digest"]

    small = dict(first["shrink"])[shared]
    Path(small).touch()
    made = index("extra")
    assert made["apps"]["a.desktop"][2] == small
    assert made["digest"] != first["digest"]
    assert [pair[0] for pair in made["shrink"]] == [generic]
    Path(small).unlink()
    assert index("extra")["apps"]["a.desktop"][2] == shared

    write(system, "b", "Name=C")  # in place, so the folder stays unchanged
    assert index("extra")["apps"]["b.desktop"][0] == "c"
    write(user, "new", "Name=N")
    assert "new.desktop" in index("extra")["apps"]
    # A folder the theme names appears with the first icon put in it.
    (system / "icons/hicolor/scalable/apps").mkdir(parents=True)
    (system / "icons/hicolor/scalable/apps/late.svg").touch()
    assert index("extra")["apps"]["unknown.desktop"][2].endswith("late.svg")
    cache.write_text("{")
    assert index("extra")["apps"]["a.desktop"][1] == "\nopis\nx y\n"
print("search index: ok")
