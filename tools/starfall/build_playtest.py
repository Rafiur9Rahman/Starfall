"""Make isolated, private North Bridge or Living World playtests. No upload or game profile access."""
import argparse
import hashlib
import os
import platform
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

from build_desktop import ENGINE, GUIDES, HERE, ROOT, TEMPLATE_DIR, TEMPLATES, install_templates, stage_game
from test_desktop import PROFILE, RUNTIME, extract_windows, inventory, isolated, require, smoke

USER_DIR = PROFILE.with_name("Starfall North Bridge playtest")
START = "Play Starfall.cmd"
GUIDE = "START HERE.txt"
WINDOWS = "Starfall-Combat-Windows-x64.zip"
SOURCE = "Starfall-Combat-source.zip"
MAX_SECONDS = 420
LIMIT = 12000
POST_FRAMES = 48000
PEER_TIMEOUT = 900
LIVING_PROFILE = PROFILE.with_name("Starfall Living World playtest")
LIVING_SOURCE = "Starfall-Living-World-source.zip"
LIVING_WIN = "Starfall-Living-World-Windows-x64.zip"
LINUX_PLAYER = "linux_release.x86_64"


def run(command, cwd, env):
    print("Running", *(str(s) for s in command[1:]), flush=True)
    result = subprocess.run(command, env=env, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            timeout=MAX_SECONDS, encoding="utf-8", errors="replace")
    text = result.stdout
    issues = [line for line in text.splitlines() if "ERROR:" in line or "WARNING:" in line]
    require(not result.returncode and "ERROR:" not in text and "Godot Engine v" + TEMPLATE_DIR in text,
            "\n".join(issues[:8]) + "\n" + text[-1600:])
    for issue in issues:
        print(issue)
    return text


def play_twice(where, command, script, marker, checks=None, frames=LIMIT):
    env, _ = isolated(where)
    if checks:
        env["STARFALL_PLAYTEST_CHECK"] = str(checks)
    total = 0
    for extra in ([], ["--", "--resume"]):
        out = run([*command, "--headless", "--fixed-fps", "60", "--quit-after", str(frames),
                   "--script", HERE / script, *extra], where, env)
        require(marker + " failures: 0" in out, "Missing " + marker + " result\n" + out[-1500:])
        total += sum(line.startswith("PASS ") for line in out.splitlines())
    print("PASS extracted", where.name, total, marker.lower(), "assertions over two runs", flush=True)


def check_scripts(root, living):
    # Keep the external scripts together, with relative inheritance.
    # Their res:// game paths still point to the selected PCK or source ZIP.
    drivers = ("living_check.gd", "road_book_check.gd", "traffic_check.gd",
               "companions_check.gd", "mail_coach_check.gd") if living else ("combat_check.gd",)
    for name in ("check.gd", "town_check.gd", *drivers):
        code = (ROOT / "room_3d" / name).read_text(encoding="utf-8")
        for base in ("check.gd", "town_check.gd"):
            code = code.replace(f'extends "res://room_3d/{base}"', f'extends "{base}"')
        (root / name).write_text(code, encoding="utf-8")
    return [root / name for name in drivers]


def living_checks(where, command, drivers):
    for driver in drivers:
        profile = where / driver.stem
        env, _ = isolated(profile)
        env["STARFALL_PLAYTEST_CHECK"] = str(driver)
        marker = driver.stem.removesuffix("_check").replace("_", " ").upper() + " failures: 0"
        out = run([*command, "--headless", "--fixed-fps", "60", "--quit-after", str(LIMIT),
                   "--script", HERE / "playtest_check.gd"], profile, env)
        require(marker in out, "Missing " + marker + "\n" + out[-1500:])
        count = sum(line.startswith("PASS ") for line in out.splitlines())
        print("PASS extracted", where.name, count, driver.stem, flush=True)


def build(root, args):
    editor = args.godot
    env, _ = isolated(root / "editor")
    data = Path(env["APPDATA"]) / "Godot" if os.name == "nt" else Path(env["XDG_DATA_HOME"]) / "godot"
    templates = data / "export_templates" / TEMPLATE_DIR
    binaries = [name for name in TEMPLATES if name != "macos.zip"]
    linux = platform.system() == "Linux" and platform.machine() == "x86_64"
    if linux:
        binaries.append(LINUX_PLAYER)
    install_templates(args.templates, templates, binaries)
    game = root / "game"
    version = stage_game(game)
    config = game / "project.godot"
    text = config.read_text(encoding="utf-8")
    require(PROFILE.as_posix() in text, "Unexpected production profile")
    user_dir = LIVING_PROFILE if args.living else USER_DIR
    config.write_text(text.replace(PROFILE.as_posix(), user_dir.as_posix()), encoding="utf-8")
    protocol = re.search(r"^const PROTOCOL := (\d+)$", (game / "room_3d/party.gd").read_text(encoding="utf-8"), re.M)[1]
    current = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    if subprocess.check_output(["git", "status", "--porcelain", "--", *("room_3d", "project.godot",
                               "export_presets.cfg", "tools/starfall", "autoload", "data/theme")], cwd=ROOT):
        current += " (development copy)"
    print("Staged", current, flush=True)
    runtime = sorted(f for f in game.rglob("*") if f.is_file())
    require(all((game / "room_3d" / name).is_file() for name in RUNTIME), "Incomplete game")
    require(not any("check" in f.stem or "Studio" in f.parts for f in runtime), "Development resources")
    notices = root / "LICENSES.txt"
    run([editor, "--headless", "--path", game, "--script", HERE / "engine_notices.gd", "--", notices], root, env)
    require(notices.stat().st_size > 0, "Missing engine notices")
    with notices.open("a", encoding="utf-8") as stream:
        stream.write("\n\n" + (ROOT / "room_3d/audio/SOURCES.md").read_text(encoding="utf-8"))
    instructions = (HERE / ("quick_living.txt" if args.living else "quick_start.txt")).read_text(encoding="utf-8")
    name = "Living World" if args.living else "North Bridge training"
    header = f"Private playtest    /    Godot {ENGINE}\n{name}    {current}\n\n"
    destination = "Separate saves in %APPDATA%\\" + str(user_dir).replace("/", "\\") + "."
    sources = root / (LIVING_SOURCE if args.living else SOURCE)
    with ZipFile(sources, "w", ZIP_DEFLATED) as bundle:
        for item in runtime:
            bundle.write(item, item.relative_to(root).as_posix())
        launch = ("Drag the standard Godot 4.7.2 Windows EXE onto Play Starfall.cmd.\n"
                  "   It imports game/project.godot and stores test saves in Playtest data.\n"
                  "   You can also put the engine beside the CMD file and double-click it.\n"
                  "   On Linux, import game/project.godot in Godot 4.7.2 and press F5.")
        guide = header + instructions.format(launch=launch, signing="Engine provided by the tester.",
                                             version=version, protocol=protocol)
        bundle.writestr(GUIDE, guide)
        bundle.write(notices, notices.name)
        bundle.writestr(START, (HERE / "playtest_launcher.cmd").read_text(encoding="utf-8").replace("\n", "\r\n"))
    win = root / "Windows"
    win.mkdir()
    run([editor, "--headless", "--path", game, "--import"], root, env)
    run([editor, "--headless", "--path", game, "--export-release", "Starfall Windows", win / "Starfall.exe"], root, env)
    binary = root / (LIVING_WIN if args.living else WINDOWS)
    with ZipFile(binary, "w", ZIP_DEFLATED) as bundle:
        for item in sorted(win.rglob("*")):
            if item.is_file():
                bundle.write(item, item.relative_to(win).as_posix())
        launch, signing = GUIDES["Windows"]
        guide = header + destination + "\n" + signing + "\n\n" + instructions.format(
            launch=launch, signing="This playtest uses its own profile.", version=version, protocol=protocol)
        bundle.writestr(GUIDE, guide)
        bundle.write(notices, notices.name)

    # Read back both actual ZIPs, with no dependency on the editor import.
    extracted = root / "extracted"
    with ZipFile(binary) as bundle:
        extract_windows(bundle, extracted / "binary")
    with ZipFile(sources) as bundle:
        names = inventory(bundle)
        require(names == {GUIDE, notices.name, START, *(item.relative_to(root).as_posix() for item in runtime)},
                "Source playtest contains unexpected files")
        bundle.extractall(extracted / "source")
    scripts = check_scripts(root, args.living)
    source = extracted / "source/game"
    source_command = [editor, "--path", source]
    run([*source_command, "--headless", "--import"], root, env)
    windows_command = [editor, "--main-pack", extracted / "binary/Starfall.pck"]
    for name, command in (("source", source_command), ("Windows-PCK", windows_command)):
        smoke(root / ("boot-" + name), command, name, user_dir)
        if args.living:
            living_checks(root / name, command, scripts)
            play_twice(root / ("post-" + name), command, "controller_post.gd", "CONTROLLER START", frames=POST_FRAMES)
        else:
            play_twice(root / name, command, "playtest_check.gd", "COMBAT", scripts[0])
        play_twice(root / ("pad-" + name), command, "controller_start.gd", "CONTROLLER START")
    if os.name == "nt":
        smoke(root / "native", [extracted / "binary/Starfall.exe"], "Windows native", user_dir)
    elif linux:
        # Release templates ignore path overrides. A matching basename
        # picks up the exact PCK that came from the Windows ZIP.
        player = extracted / "binary/Starfall"
        shutil.copyfile(templates / LINUX_PLAYER, player)
        player.chmod(0o700)
        smoke(root / "native", [player], "Linux release template with Windows-PCK", user_dir)
        require(not (root / "native/Roaming" / PROFILE).exists(), "Unexpected production save folder")
        print("Windows game data verified on Linux. The PE and CMD still need native Windows testing.")
    if args.party:
        peers = ROOT / "room_3d/party_check.mjs"
        mode = "--living-pack" if args.living else "--combat-pack"
        subprocess.run(["node", peers, mode, extracted / "binary/Starfall.pck"],
                       env=dict(env, GODOT_BIN=editor), cwd=ROOT, timeout=PEER_TIMEOUT, check=True)
    args.output.mkdir(parents=True, exist_ok=True)
    for path in (binary, sources):
        with path.open("rb") as stream:
            print(hashlib.file_digest(stream, "sha256").hexdigest(), path.name)
        shutil.copyfile(path, args.output / path.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--templates", type=Path, required=True, help="Official Godot 4.7.2 standard templates.tpz")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--living", action="store_true", help="Build and check the private Phase 5 playtest")
    parser.add_argument("--party", action="store_true", help="Exercise the extracted PCK with four local ENet peers")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="StarfallChecks-playtest-") as work:
        build(Path(work).resolve(), args)


if __name__ == "__main__":
    main()
