"""Build standalone Starfall releases from a clean copy of the 3D runtime."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

if __package__:
    from .desktop_metadata import stamp_presets
else:
    from desktop_metadata import stamp_presets

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
ENGINE = "4.7.2"
TEMPLATE_DIR = ENGINE + ".stable"
ARCHIVE_HASH = "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011"
TEMPLATES = ("windows_release_x86_64.exe", "windows_release_x86_64_console.exe", "macos.zip", "version.txt")
SHARED = (
    "project.godot", "export_presets.cfg", "autoload/event_bus.gd", "autoload/settings.gd",
    "data/theme/oracle_theme.tres", "data/theme/shop_serif.tres", "default_bus_layout.tres",
)
GAME = ("opening.tscn", "room.tscn", "road_mask.res", "kingdom_relief.res", "kingdom_roads.res", "kingdom_chart.res", "starfall.svg")
ANSI = re.compile(r"\x1b\[[0-9;]*m")
PLAYER_GUIDES = {
    "Windows": ROOT / "docs/players/Starfall-Windows.docx",
    "macOS": ROOT / "docs/players/Starfall-Mac.docx",
}
GUIDES = {
    "Windows": ("Double-click Starfall.exe. Keep Starfall.pck beside it.",
                "This Windows build is unsigned. Only open a copy you trust."),
    "macOS": ("Open Starfall.app on an Intel or Apple Silicon Mac.",
              "This build is ad-hoc signed and has no Apple notarization. macOS\n"
              "may block it. If you trust the sender and have verified the file,\n"
              "see Apple's guide for opening an app from an unidentified developer.\n"
              "https://support.apple.com/102445"),
}


def install_templates(archive, base, templates=TEMPLATES):
    with archive.open("rb") as fp:
        if hashlib.file_digest(fp, "sha256").hexdigest() != ARCHIVE_HASH:
            raise RuntimeError("Expected the official Godot 4.7.2 standard export_templates.tpz")
    base.mkdir(parents=True)
    with ZipFile(archive) as bundle:
        for name in templates:
            with bundle.open("templates/" + name) as src, (base / name).open("wb") as dst:
                shutil.copyfileobj(src, dst)


def stage_game(stage):
    for name in SHARED:
        (stage / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, stage / name)
    game = stage / "room_3d"
    game.mkdir()
    for path in (ROOT / "room_3d").iterdir():
        if path.stem.endswith("check") or path.stem in {"scenery_bench", "lodge_preview"}:
            continue
        if path.name in GAME or path.match("view_*.res") or path.suffix in {".gd", ".gdshader", ".gdshaderinc"}:
            shutil.copyfile(path, game / path.name)
    # Keep the baked rigs and technique shaders in both desktop exports.
    # Authoring recipes are used in the editor only.
    armoury = ROOT / "room_3d/armoury"
    for folder in (armoury, armoury / "models", armoury / "vfx"):
        for path in folder.iterdir():
            if path.suffix not in {".gd", ".gdshader", ".gdshaderinc", ".scn"}:
                continue
            dest = stage / path.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
    # The trials are loaded only when selected. Their distinct 3D worlds
    # use the same baked kit and the dedicated shared combat cues.
    for path in (ROOT / "room_3d/expeditions").rglob("*"):
        if path.suffix in {".gd", ".gdshader", ".tscn", ".scn", ".res", ".wav"}:
            dest = stage / path.relative_to(ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, dest)
    for path in (ROOT / "room_3d/audio").rglob("*.res"):
        dest = stage / path.relative_to(ROOT)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, dest)
    shots = game / "opening"
    shots.mkdir()
    for name in ("first.jpg", "dawn.jpg", "morning.ogv", "music.ogg", "ambience.ogg"):
        shutil.copyfile(ROOT / "room_3d/opening" / name, shots / name)
    config = (stage / "project.godot").read_text(encoding="utf-8")
    if 'run/main_scene="res://room_3d/opening.tscn"' not in config:
        raise RuntimeError("Unexpected main scene")
    return stamp_presets(stage)


def build(root, args):
    appdata = root / "profile"
    env = dict(os.environ, APPDATA=str(appdata), LOCALAPPDATA=str(root / "local"))
    stage = root / "source"
    version = stage_game(stage)
    print("Checking templates and staging", version, flush=True)
    install_templates(args.templates, appdata / "Godot/export_templates" / TEMPLATE_DIR)

    def godot(*options):
        proc = subprocess.run([str(args.godot), "--headless", "--path", str(stage), *map(str, options)],
                              cwd=stage, env=env, capture_output=True, timeout=180)
        log = ANSI.sub("", (proc.stdout + proc.stderr).decode(errors="replace"))
        lines = [s for s in log.splitlines() if "ERROR:" in s or "WARNING:" in s]
        if proc.returncode or "ERROR:" in log or "Godot Engine v" + TEMPLATE_DIR not in log:
            raise RuntimeError("\n".join(lines[:12]) + "\n" + log[-1750:])
        for line in lines:
            print(line)

    godot("--import")
    notices = root / "LICENSES.txt"
    godot("--script", HERE / "engine_notices.gd", "--", notices)
    if not notices.stat().st_size:
        raise RuntimeError("Missing engine license notices")
    with notices.open("a", encoding="utf-8") as out:
        out.write("\n\n" + (ROOT / "room_3d/audio/SOURCES.md").read_text(encoding="utf-8"))
    win = root / "windows"
    win.mkdir()
    win_zip = root / f"Starfall-{version}-Windows-x64.zip"
    mac_zip = root / f"Starfall-{version}-macOS-Universal.zip"
    print("Exporting Windows x64", flush=True)
    godot("--export-release", "Starfall Windows", win / "Starfall.exe")
    with ZipFile(win_zip, "w", ZIP_DEFLATED) as bundle:
        for file in win.rglob("*"):
            if file.is_file():
                bundle.write(file, file.relative_to(win).as_posix())
    print("Exporting universal macOS app", flush=True)
    # Godot writes the Unix permissions of the executable into its ZIP.
    # Append the guide outside the signed bundle without repacking it.
    godot("--export-release", "Starfall macOS", mac_zip)
    guide = (HERE / "quick_start.txt").read_text(encoding="utf-8")
    party = (stage / "room_3d/party.gd").read_text(encoding="utf-8")
    protocol = re.search(r"^const PROTOCOL := (\d+)$", party, re.M).group(1)
    for archive, target in [(win_zip, "Windows"), (mac_zip, "macOS")]:
        launch, signing = GUIDES[target]
        with ZipFile(archive, "a", ZIP_DEFLATED) as bundle:
            bundle.writestr("START HERE.txt", guide.format(launch=launch, signing=signing, version=version, protocol=protocol))
            bundle.write(notices, notices.name)
            player_guide = PLAYER_GUIDES[target]
            bundle.write(player_guide, player_guide.name)
    tests = [os.sys.executable, "-B", str(HERE / "test_desktop.py"), str(win_zip), str(mac_zip),
             "--godot", str(args.godot)]
    previous = args.previous or [
        p for p in (ROOT / "build/Starfall-0.17.0-Windows-x64.zip",
                    ROOT / "build/Starfall-0.16.1-Windows-x64.zip",
                    ROOT / "build/Starfall-0.12.0-Windows-x64.zip",
                    ROOT / "build/Starfall-0.11.1-Windows-x64.zip") if p.is_file()
    ]
    for archive in previous:
        tests.extend(["--previous", str(archive.resolve())])
    subprocess.run(tests, check=True, cwd=HERE)
    args.output.mkdir(parents=True, exist_ok=True)
    sums = []
    for archive in [win_zip, mac_zip]:
        with archive.open("rb") as fp:
            sums.append(hashlib.file_digest(fp, "sha256").hexdigest() + "  " + archive.name)
        destination = args.output / archive.name
        shutil.copyfile(archive, destination)
        print(destination)
    (args.output / f"Starfall-{version}-SHA256.txt").write_text("\n".join(sums) + "\n", encoding="ascii")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--templates", type=Path, required=True)
    parser.add_argument("--godot", type=Path, default=Path.home() / "Desktop" / f"Godot_v{ENGINE}-stable_win64_console.exe")
    parser.add_argument("--previous", action="append", type=Path, help="Verified older Windows ZIP for migration tests")
    parser.add_argument("--output", type=Path, default=ROOT / "build")
    options = parser.parse_args()
    options.godot = options.godot.resolve()
    with tempfile.TemporaryDirectory(prefix="StarfallBuild-") as folder:
        build(Path(folder).resolve(), options)
