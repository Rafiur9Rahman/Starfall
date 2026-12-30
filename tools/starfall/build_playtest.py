"""Make isolated Starfall playtests with separate save profiles. No upload or game profile access."""
import argparse
import hashlib
import os
import platform
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

from build_desktop import ENGINE, GUIDES, HERE, ROOT, TEMPLATE_DIR, TEMPLATES, install_templates, stage_game
from desktop_metadata import BUNDLE_ID, check_playtest
from test_desktop import PROFILE, RUNTIME, extract_windows, inventory, isolated, require, smoke, verify_mac

USER_DIR = PROFILE.with_name("Starfall North Bridge playtest")
START = "Play Starfall.cmd"
GUIDE = "START HERE.txt"
WINDOWS = "Starfall-Combat-Windows-x64.zip"
SOURCE = "Starfall-Combat-source.zip"
MAX_SECONDS = 420
LIMIT = 12000
POST_FRAMES = 48000
PEER_TIMEOUT = 1200
LIVING_PROFILE = PROFILE.with_name("Starfall Living World playtest")
LIVING_SOURCE = "Starfall-Living-World-source.zip"
LIVING_WIN = "Starfall-Living-World-Windows-x64.zip"
GUILD_PROFILE = PROFILE.with_name("Starfall Eight Guilds playtest")
GUILD_SOURCE = "Starfall-Guild-source.zip"
GUILD_WIN = "Starfall-Guild-Windows-x64.zip"
GUILD_MAC = "Starfall-Guild-macOS-Universal.zip"
DEEP_PROFILE = PROFILE.with_name("Starfall Underways playtest")
DEEP_SOURCE = "Starfall-Underways-source.zip"
DEEP_WIN = "Starfall-Underways-Windows-x64.zip"
DEEP_MAC = "Starfall-Underways-macOS-Universal.zip"
HOME_PROFILE = PROFILE.with_name("Starfall Clover Row playtest")
HOME_SOURCE = "Starfall-Clover-Row-source.zip"
HOME_WIN = "Starfall-Clover-Row-Windows-x64.zip"
HOME_MAC = "Starfall-Clover-Row-macOS-Universal.zip"
TRADE_PROFILE = PROFILE.with_name("Starfall Quay Stores playtest")
TRADE_SOURCE = "Starfall-Quay-Stores-source.zip"
TRADE_WIN = "Starfall-Quay-Stores-Windows-x64.zip"
TRADE_MAC = "Starfall-Quay-Stores-macOS-Universal.zip"
REVIEW_PROFILE = PROFILE.with_name("Starfall Welcome playtest")
REVIEW_SOURCE = "Starfall-Welcome-source.zip"
REVIEW_WIN = "Starfall-Welcome-Windows-x64.zip"
REVIEW_MAC = "Starfall-Welcome-macOS-Universal.zip"
OAK_PROFILE = PROFILE.with_name("Starfall Oak and Road playtest")
OAK_WIN = "Starfall-Oak-and-Road-0.23.1-Windows-x64.zip"
COMBINED_PROFILE = PROFILE.with_name("Starfall 0.24.1 playtest")
COMBINED_WIN = "Starfall-0.24.1-Windows-x64.zip"
COMBINED_MAC = "Starfall-0.24.1-macOS.zip"
HALLS_PROFILE = PROFILE.with_name("Starfall Halls and Watch playtest")
HALLS_WIN = "Starfall-Halls-and-Watch-0.24.0-Windows-x64.zip"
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


def check_welcome(where, command, film):
    # These external SceneTree drivers enter through the actual main scene.
    # No inspector tools or scripted positions are shipped with the player.
    play_twice(where / "title", command, "opening_check.gd", "OPENING")
    play_twice(where / "note", command, "welcome_check.gd", "WELCOME")
    env, _ = isolated(where / "interface")
    out = run([*command, "--headless", "--fixed-fps", "60", "--quit-after", str(LIMIT),
               "--script", HERE / "interface_check.gd"], where / "interface", env)
    require("INTERFACE failures: 0" in out, "Missing interface check\n" + out[-1500:])
    print("PASS extracted", where.name, out.count("PASS "), "interface assertions", flush=True)
    if film:
        # Headless Godot does not draw the movie. Use a real graphics
        # context with a dummy audio sink, including on a virtual display.
        env, _ = isolated(where / "film")
        out = run([*command, "--windowed", "--resolution", "1280x720", "--audio-driver", "Dummy",
                   "--rendering-method", "gl_compatibility", "--fixed-fps", "60",
                   "--disable-render-loop", "--quit-after", str(LIMIT),
                   "--script", HERE / "opening_check.gd", "--", "--film"], where / "film", env)
        require("OPENING failures: 0" in out and "WRAP 2 " in out, "No second loop\n" + out[-1500:])
        for line in out.splitlines():
            if line.startswith(("Decoder ms ", "WRAP ")):
                print(where.name, line)
        print("PASS extracted", where.name, out.count("PASS "), "movie assertions", flush=True)


def check_scripts(root, args):
    # Keep the external scripts together, with relative inheritance.
    # Their res:// game paths still point to the selected PCK or source ZIP.
    drivers = ("combat_check.gd",)
    support = ("check.gd", "town_check.gd")
    if args.trades:
        drivers = ("cottage_check.gd", "quay_check.gd")
    elif args.homes:
        drivers = ("cottage_check.gd",)
    elif args.underways:
        support += ("wild_check.gd", "guild_check.gd", "branch_check.gd")
        drivers = ("survey_check.gd", "descent_check.gd", "hollows_check.gd", "underways_check.gd", "company_check.gd")
    elif args.guild:
        drivers = ("guild_check.gd", "postings_check.gd", "branch_check.gd",
                   "escort_check.gd", "keeper_check.gd", "counter_check.gd", "standing_check.gd")
    elif args.living:
        drivers = ("living_check.gd", "road_book_check.gd", "traffic_check.gd",
                   "companions_check.gd", "mail_coach_check.gd")
    for name in (*support, *drivers):
        code = (ROOT / "room_3d" / name).read_text(encoding="utf-8")
        for base in (*support, *drivers):
            code = code.replace(f'extends "res://room_3d/{base}"', f'extends "{base}"')
        (root / name).write_text(code, encoding="utf-8")
    return [root / name for name in drivers]


def scene_checks(where, command, drivers):
    for driver in drivers:
        profile = where / driver.stem
        if driver.stem == "hollows_check":
            play_twice(profile, command, "playtest_check.gd", "HOLLOWS", driver)
            continue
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
    both = args.combined or args.welcome or args.trades or args.homes or args.underways or args.guild
    binaries = [name for name in TEMPLATES if both or name != "macos.zip"]
    linux = platform.system() == "Linux" and platform.machine() == "x86_64"
    if linux:
        binaries.append(LINUX_PLAYER)
    game = root / "game"
    version = stage_game(game)
    mode = next((key for key in ("combined", "halls", "oak", "welcome", "trades", "homes") if getattr(args, key)), None)
    protocol = check_playtest(game, version, mode)
    install_templates(args.templates, templates, binaries)
    config = game / "project.godot"
    text = config.read_text(encoding="utf-8")
    require(PROFILE.as_posix() in text, "Unexpected production profile")
    if args.combined:
        user_dir, name, guide_file, source_name, win_name = (
            COMBINED_PROFILE, "Starfall 0.24.1", "quick_combined.txt", None, COMBINED_WIN)
        require(not any((args.output / f).exists() for f in (COMBINED_WIN, COMBINED_MAC)),
                "Use a fresh output directory for the combined build")
    elif args.halls:
        user_dir, name, guide_file, source_name, win_name = (
            HALLS_PROFILE, "Halls and Watch", "quick_halls.txt", None, HALLS_WIN)
        require(not (args.output / win_name).exists(), "Choose a new destination for the Halls playtest")
    elif args.oak:
        # This private pass ships one Windows ZIP. Source is handed off as
        # an incremental Git bundle. Never replace an earlier test ZIP.
        user_dir, name, guide_file, source_name, win_name = (
            OAK_PROFILE, "Oak and Road", "quick_oak.txt", None, OAK_WIN)
        require(not (args.output / win_name).exists(), "Choose an empty destination for the Oak playtest")
    elif args.welcome:
        user_dir, name, guide_file, source_name, win_name = (
            REVIEW_PROFILE, "Welcome", "quick_welcome.txt", REVIEW_SOURCE, REVIEW_WIN)
    elif args.trades:
        user_dir, name, guide_file, source_name, win_name = (
            TRADE_PROFILE, "Make a living", "quick_trades.txt", TRADE_SOURCE, TRADE_WIN)
    elif args.homes:
        user_dir, name, guide_file, source_name, win_name = (
            HOME_PROFILE, "A home of your own", "quick_homes.txt", HOME_SOURCE, HOME_WIN)
    elif args.underways:
        user_dir, name, guide_file, source_name, win_name = (
            DEEP_PROFILE, "The Underways", "quick_underways.txt", DEEP_SOURCE, DEEP_WIN)
    elif args.guild:
        user_dir, name, guide_file, source_name, win_name = (
            GUILD_PROFILE, "Guild • Eight Offices", "quick_guild.txt", GUILD_SOURCE, GUILD_WIN)
    elif args.living:
        user_dir, name, guide_file, source_name, win_name = (
            LIVING_PROFILE, "Living World", "quick_living.txt", LIVING_SOURCE, LIVING_WIN)
    else:
        user_dir, name, guide_file, source_name, win_name = (
            USER_DIR, "North Bridge training", "quick_start.txt", SOURCE, WINDOWS)
    if args.combined:
        text += "\n[starfall]\nplaytest/dungeons=true\n"
    config.write_text(text.replace(PROFILE.as_posix(), user_dir.as_posix()), encoding="utf-8")
    if both:
        # Allow both bundles to coexist if the tester keeps the regular
        # Starfall app in Applications.
        presets = game / "export_presets.cfg"
        original = presets.read_text(encoding="utf-8")
        bundle_id = f'application/bundle_identifier="{BUNDLE_ID}"'
        require(bundle_id in original, "Expected Starfall bundle identifier")
        suffix = ".combined241" if args.combined else ".welcome23" if args.welcome else ".trades22" if args.trades else ".homes21" if args.homes else ".underways20" if args.underways else ".guild19"
        presets.write_text(original.replace(bundle_id, bundle_id[:-1] + suffix + '"'), encoding="utf-8")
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
    instructions = (HERE / guide_file).read_text(encoding="utf-8")
    header = f"Private playtest    /    Godot {ENGINE}\n{name}    {current}\n\n"
    destination = "Separate saves in %APPDATA%\\" + str(user_dir).replace("/", "\\") + "."
    sources = root / source_name if source_name else None
    if sources:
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
    binary = root / win_name
    with ZipFile(binary, "w", ZIP_DEFLATED) as bundle:
        for item in sorted(win.rglob("*")):
            if item.is_file():
                bundle.write(item, item.relative_to(win).as_posix())
        launch, signing = GUIDES["Windows"]
        guide = header + destination + "\n" + signing + "\n\n" + instructions.format(
            launch=launch, signing="This playtest uses its own profile.", version=version, protocol=protocol)
        bundle.writestr(GUIDE, guide)
        bundle.write(notices, notices.name)

    outputs = [binary, sources] if sources else [binary]
    if both:
        mac = root / (COMBINED_MAC if args.combined else REVIEW_MAC if args.welcome else TRADE_MAC if args.trades else HOME_MAC if args.homes else DEEP_MAC if args.underways else GUILD_MAC)
        run([editor, "--headless", "--path", game, "--export-release", "Starfall macOS", mac], root, env)
        launch, signing = GUIDES["macOS"]
        # Leave the signed app bundle and its Unix executable flag intact.
        with ZipFile(mac, "a", ZIP_DEFLATED) as bundle:
            guide = header + instructions.format(launch=launch, signing=signing, version=version, protocol=protocol)
            bundle.writestr(GUIDE, guide)
            bundle.write(notices, notices.name)
        outputs.append(mac)

    # Read back the actual ZIPs, with no dependency on the editor import.
    extracted = root / "extracted"
    with ZipFile(binary) as bundle:
        extract_windows(bundle, extracted / "binary", version=version)
    if sources:
        with ZipFile(sources) as bundle:
            names = inventory(bundle)
            require(names == {GUIDE, notices.name, START, *(item.relative_to(root).as_posix() for item in runtime)},
                    "Source playtest contains unexpected files")
            bundle.extractall(extracted / "source")
    scripts = [] if args.welcome or args.oak or args.halls or args.combined else check_scripts(root, args)
    checks = []
    if sources:
        source_command = [editor, "--path", extracted / "source/game"]
        run([*source_command, "--headless", "--import"], root, env)
        checks.append(("source", source_command))
    windows_command = [editor, "--main-pack", extracted / "binary/Starfall.pck"]
    checks.append(("Windows-PCK", windows_command))
    if both:
        mac_pack = extracted / "macOS.pck"
        with ZipFile(mac) as bundle:
            mac_pack.write_bytes(bundle.read(verify_mac(bundle, version=version, suffix=suffix, desktop=False)))
        checks.append(("macOS-PCK", [editor, "--main-pack", mac_pack]))
    for name, command in checks:
        smoke(root / ("boot-" + name), command, name, user_dir)
        if args.welcome or args.oak or args.halls or args.combined:
            check_welcome(root / name, command, args.film)
            if args.oak or args.halls or args.combined:
                routes = ["breakfast", "oak", "mine"]
                if args.halls or args.combined:
                    routes.append("halls")
                if args.combined:
                    routes.extend(["trials", "tour"])
                for route in routes:
                    play_twice(root / (route + "-" + name), command, f"controller_{route}.gd",
                               "CONTROLLER START", frames=POST_FRAMES)
        elif args.living or both:
            scene_checks(root / name, command, scripts)
            if args.living:
                play_twice(root / ("post-" + name), command, "controller_post.gd", "CONTROLLER START", frames=POST_FRAMES)
            if args.trades:
                play_twice(root / ("store-" + name), command, "controller_trade.gd", "CONTROLLER START", frames=POST_FRAMES)
            if args.trades or args.homes:
                play_twice(root / ("home-" + name), command, "controller_home.gd", "CONTROLLER START", frames=POST_FRAMES)
            if args.underways:
                play_twice(root / ("mine-" + name), command, "controller_mine.gd", "CONTROLLER START", frames=POST_FRAMES)
            if args.guild:
                play_twice(root / ("tin-" + name), command, "controller_guild.gd", "CONTROLLER START", frames=POST_FRAMES)
                play_twice(root / ("guard-" + name), command, "controller_guard.gd", "CONTROLLER START", frames=POST_FRAMES)
                play_twice(root / ("ward-" + name), command, "controller_ward.gd", "CONTROLLER START", frames=POST_FRAMES)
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
        if args.combined:
            # The newer sessions use one pack at a time. Older mixed-pack
            # scenarios verify Windows and macOS can join the same host.
            modes = ("--halls-pack", "--combat-pack", "--kitchens-pack", "--desks-pack",
                     "--wild-packs", "--depths-packs", "--welcome-packs")
        elif args.halls:
            modes = ("--halls-pack", "--desks-pack", "--kitchens-pack", "--welcome-pack", "--living-pack", "--guild-pack")
        elif args.oak:
            modes = ("--kitchens-pack", "--welcome-pack", "--living-pack")
        elif args.welcome:
            modes = ("--welcome-packs", "--trades-packs", "--homes-packs", "--depths-packs", "--branches-packs")
        elif args.trades:
            modes = ("--trades-packs", "--homes-packs", "--depths-packs", "--branches-packs")
        elif args.homes:
            modes = ("--homes-packs",)
        elif args.underways:
            modes = ("--depths-packs",)
        elif args.guild:
            modes = ("--guild-packs", "--branches-packs")
        else:
            modes = ("--living-pack" if args.living else "--combat-pack",)
        for mode in modes:
            command = ["node", peers, mode, extracted / "binary/Starfall.pck"]
            if both and mode.endswith("-packs"):
                command.append(mac_pack)
            subprocess.run(command, env=dict(env, GODOT_BIN=editor), cwd=ROOT, timeout=PEER_TIMEOUT, check=True)
    args.output.mkdir(parents=True, exist_ok=True)
    for path in outputs:
        with path.open("rb") as stream:
            print(hashlib.file_digest(stream, "sha256").hexdigest(), path.name)
        shutil.copyfile(path, args.output / path.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--templates", type=Path, required=True, help="Official Godot 4.7.2 standard templates.tpz")
    parser.add_argument("--output", type=Path, required=True)
    playtest = parser.add_mutually_exclusive_group()
    playtest.add_argument("--living", action="store_true", help="Build and check the private Phase 5 playtest")
    playtest.add_argument("--guild", action="store_true", help="Check Phase 6 for Windows and universal macOS")
    playtest.add_argument("--underways", action="store_true", help="Build and verify Phase 7 for Windows and macOS")
    playtest.add_argument("--homes", action="store_true", help="Build and verify Clover Row for Windows and macOS")
    playtest.add_argument("--trades", action="store_true", help="Build and verify Quay Stores for Windows and macOS")
    playtest.add_argument("--welcome", action="store_true", help="Build the Welcome review for Windows and macOS")
    playtest.add_argument("--oak", action="store_true", help="Build Oak and Road for private Windows x64 testing")
    playtest.add_argument("--combined", action="store_true", help="Build Starfall 0.24.1 for Windows and macOS")
    playtest.add_argument("--halls", action="store_true", help="Build Halls and Watch for private Windows x64 testing")
    parser.add_argument("--film", action="store_true", help="Also decode two title loops per runtime. Requires a display.")
    parser.add_argument("--party", action="store_true", help="Exercise the extracted PCK with four local ENet peers")
    args = parser.parse_args()
    if args.film and not (args.welcome or args.oak or args.halls or args.combined):
        parser.error('--film requires --welcome, --oak, --halls or --combined')
    with tempfile.TemporaryDirectory(prefix="StarfallChecks-playtest-") as work:
        build(Path(work).resolve(), args)


if __name__ == "__main__":
    main()
