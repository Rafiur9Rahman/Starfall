"""Check the last Town 1 writer against the staged Phase 2 runtime, without desktop packages."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

from build_desktop import ROOT, SHARED, stage_game
from test_desktop import RUNTIME, check_upgrade, isolated, require, smoke

# The reviewed 0.13.0 game and Phase 2 planning library. Use a local Git
# object so the previous writer can never come from the working tree.
BASE = "1c3568fbfd196e545546ffad121ef448c3aa6651"
IMPORT_LIMIT = 240


def check(root):
    default = Path.home() / "Desktop/Godot_v4.7.2-stable_win64_console.exe" if os.name == "nt" else "godot"
    godot = os.environ.get("GODOT_BIN", str(default))
    env, _ = isolated(root / "import")
    version = subprocess.check_output([godot, "--headless", "--version"], env=env, text=True, timeout=30)
    require(version.startswith("4.7.2."), "Use Godot 4.7.2")
    previous, current = root / "previous", root / "current"
    archive = root / "previous.zip"
    subprocess.run(["git", "archive", "--format=zip", "-o", archive, BASE, "room_3d", *SHARED],
                   cwd=ROOT, timeout=90, check=True)
    with zipfile.ZipFile(archive) as source:
        source.extractall(previous)
    release = stage_game(current)
    require(all((current / "room_3d" / name).is_file() for name in RUNTIME), "Incomplete staged runtime")
    require(not list((current / "room_3d").glob("*check.gd")), "Development checks in the runtime")
    print("PASS staged runtime", release, "and previous source", BASE)
    for tree in (previous, current):
        result = subprocess.run([godot, "--headless", "--path", tree, "--import"], cwd=root, env=env,
                                timeout=IMPORT_LIMIT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        require(result.returncode == 0 and b"ERROR:" not in result.stdout,
                f"Import failed for {tree.name}\n" + result.stdout.decode(errors="replace")[-2000:])
    new_game = [godot, "--path", current]
    smoke(root / "smoke", new_game, "staged game")
    check_upgrade(root / "upgrade", [godot, "--path", previous], [("source", new_game)], "0.13.0", [20, 19])


if __name__ == "__main__":
    if os.name != "nt" and not sys.platform.startswith("linux"):
        sys.exit("Isolated source checks support Linux and Windows.")
    with tempfile.TemporaryDirectory(prefix="StarfallChecks-upgrade-") as folder:
        check(Path(folder).resolve())
