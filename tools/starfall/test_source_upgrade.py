"""Check previous source writers against a clean copy of the current runtime."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

from build_desktop import ROOT, SHARED, stage_game
from test_desktop import RUNTIME, check_upgrade, isolated, require, smoke

# Exercise the actual earlier writers. No previous release is
# assembled from the current checkout.
WRITERS = (
    ("1c3568fbfd196e545546ffad121ef448c3aa6651", "0.13.0", [20, 19]),
    ("310f91fc9fe5eff620f227b4d97288d01b8d2507", "0.14.0", [21, 20]),
    ("d044fb62b12b187c004e3f16a16ec05192a934a8", "0.15.0", [21, 20]),
    ("8d054a467b3ac85bb65c7957ca889a3eeb05ca20", "0.15.1", [22, 21]),
    ("604e2afc60c0af9cd49a63687765a91f21be58b5", "0.16.0", [23, 22]),
    ("e5b1da907306b801770ab171b4714d9c6bc033d6", "0.16.1", [24, 23]),
    ("e14e5b614bb234631e48af7a0b3b7ea34fdad894", "0.17.0", [25, 24]),
    ("7de8abd7efbf6988f2d8879edeec06fba7ff2b54", "0.18.0", [26, 25]),
    ("121786134a180ddaa2d89b5249ebdd503d2b53ce", "0.19.0", [27, 26]),
    ("23b2aadc9227b853294af7d01a3961f852ef726e", "0.19.1", [27, 26]),
    ("aa211c2ff22add096af32372550e80916bd84df3", "0.20.0", [28, 27]),
    ("5ba21865d63ff519cdd0bfb4b10b52d2d1a0f47d", "0.21.0", [29, 28]),
    ("5c9abd3f1f4358d29143ebcfe87cf231f9109a81", "0.22.0", [30, 29]),
    ("91bf0797087e3ab6d6419f48e380de10e8728661", "0.23.0", [30, 29]),
    ("65107f113aa3d5a285961c6191c288f1304321ca", "0.23.1", [31, 30]),
)
IMPORT_LIMIT = 240


def check(root):
    default = Path.home() / "Desktop/Godot_v4.7.2-stable_win64_console.exe" if os.name == "nt" else "godot"
    godot = os.environ.get("GODOT_BIN", str(default))
    env, _ = isolated(root / "import")
    version = subprocess.check_output([godot, "--headless", "--version"], env=env, text=True, timeout=30)
    require(version.startswith("4.7.2."), "Use Godot 4.7.2")
    current = root / "current"
    release = stage_game(current)
    require(all((current / "room_3d" / name).is_file() for name in RUNTIME), "Incomplete staged runtime")
    require(not list((current / "room_3d").glob("*check.gd")), "Development checks in the runtime")
    print("PASS staged runtime", release)

    def prepare(tree):
        result = subprocess.run([godot, "--headless", "--path", tree, "--import"], cwd=root, env=env,
                                timeout=IMPORT_LIMIT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        require(result.returncode == 0 and b"ERROR:" not in result.stdout,
                f"Import failed for {tree.name}\n" + result.stdout.decode(errors="replace")[-2000:])
    prepare(current)
    new_game = [godot, "--path", current]
    smoke(root / "smoke", new_game, "staged game")
    # A full previous tree now includes a title film. Bound disk use to
    # one old writer and the new game, with a fresh profile for each pair.
    for revision, version, schemas in WRITERS:
        with tempfile.TemporaryDirectory(prefix="writer-", dir=root) as temporary:
            previous = Path(temporary) / version
            archive = Path(temporary) / (version + ".zip")
            subprocess.run(["git", "archive", "--format=zip", "-o", archive, revision, "room_3d", *SHARED],
                           cwd=ROOT, timeout=90, check=True)
            with zipfile.ZipFile(archive) as source:
                source.extractall(previous)
            print("PASS archived source", version, revision)
            prepare(previous)
            check_upgrade(root / ("upgrade-" + version), [godot, "--path", previous],
                          [("source", new_game)], version, schemas)


if __name__ == "__main__":
    if os.name != "nt" and not sys.platform.startswith("linux"):
        sys.exit("Isolated source checks support Linux and Windows.")
    with tempfile.TemporaryDirectory(prefix="StarfallChecks-upgrade-") as folder:
        check(Path(folder).resolve())
