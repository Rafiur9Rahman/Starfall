"""Verify Starfall's own release ZIPs. Run on Windows with WINDOWS.zip MACOS.zip."""

import argparse
import hashlib
import json
import os
from pathlib import Path, PureWindowsPath
import plistlib
import re
import stat
import struct
import subprocess
import tempfile
import zipfile


if __package__:
    from .build_desktop import PLAYER_GUIDES, ROOT
    from .desktop_metadata import project_version, verify_mac_info, verify_windows_info
else:
    from build_desktop import PLAYER_GUIDES, ROOT
    from desktop_metadata import project_version, verify_mac_info, verify_windows_info

PREVIOUS_NAMES = ("Starfall-0.17.0-Windows-x64.zip", "Starfall-0.16.1-Windows-x64.zip", "Starfall-0.16.0-Windows-x64.zip", "Starfall-0.15.1-Windows-x64.zip", "Starfall-0.13.0-Windows-x64.zip", "Starfall-0.12.0-Windows-x64.zip")
PREVIOUS = {
    "18593094a9efe6c035e894b8be284a4918ca72df0ec155e9d15e0ce440e8a2a9": ("0.17.0", [25, 24]),
    "506dbc63070ba9f6fac738c80f31c6e623cb78126ed4f4c85a8e83a50a2fecdb": ("0.16.1", [24, 23]),
    "e3f7760f8c42a14887622785c940f2da3e742b50b9cb4260f121728155b602c0": ("0.16.0", [23, 22]),
    "9e3a5ce5171e72a0657fe6a71f4b4727d546b3ddd3a5886778efc4f1fb59c6fd": ("0.15.1", [22, 21]),
    "bf9f5b40263351b07d894a488c5b2d862afbfe39e43773e74cbf5e982d326586": ("0.11.1", [9, 8]),
    "361f3cab00e9cbf46ea41dfa97a00a08d4649ec69e55bf04c5c1aae75c5521fc": ("0.12.0", [16, 15]),
    "88debc92bb8254571b2f15d21976e60c9662d2d811734fb81e74fabde5647077": ("0.13.0", [20, 19]),
}
SOLO_SCHEMA, HOST_SCHEMA = 32, 31
NEW_ORDER = {"stage": 0, "slice": ""}
COPPER_PER_GOLD = 100
MIGRATION = ("migration-solo.json", "migration-hosted.json")
MIGRATION_SCRIPT = Path(__file__).resolve().with_name("upgrade_pack.gd")
RUNTIME = (
    "welcome_note.gd", "field_panels.gd", "dialogue_words.gd", "reply_list.gd", "speaker_mark.gd",
    "opening.tscn", "opening.gd", "title_input.gd", "title_card.gd", "game_entry.gd", "local_view.gd", "save_index.gd",
    *(f"opening/{asset}" for asset in ("first.jpg", "dawn.jpg", "morning.ogv", "music.ogg", "ambience.ogg")),
    *(f"deep_{name}.gd" for name in ("survey", "log", "share", "world", "view", "floor", "fixtures",
                                      "stone", "company", "troupe", "chart", "bulletin", "notice", "relic")),
    *(f"quay_{name}.gd" for name in ("walk", "front", "shop", "trade", "store", "ledger", "view", "cards")),
    "clover_row.gd", "counter_desk.gd", "counter_sheet.gd", "housing.gd",
    *(f"cottage_{name}.gd" for name in ("book", "plan", "view", "cards", "board")),
    "deep_echo.gdshader", "blue_tin.gd", "guild_art.gd", "guild_dispatch.gd", "guild_letter.gd", "guild_posts.gd",
    "living_world.gd", *(f"life_{part}.gd" for part in (
        "actor", "book", "coach", "company", "diary", "fade", "memory", "motion", "paths", "plan", "public",
        "records", "safety", "stand", "talk", "timetable", "tools", "watch")),
    *(f"branch_{part}.gd" for part in ("sites", "fronts", "rooms", "decor")),
    *(f"{place}_craft.gd" for place in ("public", "local", "arch", "cairn", "forge", "mill", "moss", "sail")),
    "public_joinery.gd",
    "road_watch.gd", "watch_plan.gd", "watch_tower.gd", "watch_duty.gd", "watch_guard.gd",
    *(f"view_{site}.res" for site in ("light_kitchen", "chart_hall", "mill_bakery", "grain_lodge",
                                      "cap_terrace", "bell_nursery", "shift_kitchen", "copper_guild", "beacon_inn",
                                      "watch_lodge", "arch_kitchen", "reading_hall", "star_pier", "sail_hall")),
    "kingdom.gd", "kingdom_relief.res", "kingdom_roads.res", "kingdom_chart.res",
    "city_gates.gd", "city_landmarks.gd", "regional_streets.gd", "road_guide.gd", "south_quay.gd",
    "rural_groves.gd", "wayside.gd", "waystations.gd", "world_paths.gd", "foothills.gdshader",
    "wild_habitats.gd", "wild_sync.gd", "wild_pack.gd", "wild_roamer.gd", "wild_sites.gd",
    "wild_models.gd", "wild_pose.gd", "wild_views.gd", "wild_trails.gd",
    "training_yard.gd", "combat_range.gd", "combat_field.gd", "combat_guide.gd", "combat_fighter.gd",
    "combat_sync.gd", "combat_score.gd", "combat_performer.gd", "combat_archery.gd", "combat_shield.gd",
    "combat_samples.gd", "combat_flourish.gd", "combat_flare.gdshader", "combat_item_box.gd", "combat_call.gdshader",
    "combat_astrolabe.gdshader", "combat_sound.gd",
    *(f"audio/combat/{clip}.res" for clip in (
        "hold", "single_cut", "twin_cut", "crosscut", "willow_call", "willow_shot", "starbolt",
        "hit_1", "hit_2", "hit_3", "block_1", "block_2", "block_3", "willow_shot_hit", "starbolt_hit")),
    "suncrest_route.gd", "suncrest_ground.gd", "suncrest.gdshader", "skyline.gdshader", "suncrest_pastures.gd",
    "suncrest_roadside.gd", "suncrest_mill.gd", "suncrest_village.gd", "suncrest_delivery.gd",
    "solo_slots.gd", "money.gd", "meal_plan.gd", "travel_kitchens.gd", "horse_whistle.gd", "route_clock.gd", "horse_follow.gd",
    "home_time.gd", "artisan_shops.gd", "neighbour_chat.gd", "service_lane.gd", "street_glass.gdshader",
    "audio/snort.res", "view_florist.res", "view_hospital.res", "view_loaf.res", "view_quill.res",
    "view_smith.res", "view_studio.res", "view_tailor.res", "view_portraits.res",
    "first_evening.gd", "first_evening_view.gd", "public_door.gd", "street_camera.gd",
    "speech_card.gd", "notice_board.gd", "atlas_sheet.gd", "table_service.gd",
    "hospital.gd", "orchard_stables.gd", "riding.gd", "trail_horse.gd", "observatory.gd",
    "bent_oar.gd", "apron_cloth.gd", "river_ferry.gd", "willow_bridge.gd", "river.gdshader", "road_mask.res",
)
GUIDES = {"START HERE.txt", "LICENSES.txt"}
WINDOWS_FILES = {"Starfall.exe", "Starfall.pck"} | GUIDES
RENDER_DLLS = {"libEGL.dll", "libGLESv2.dll", "D3D12/D3D12Core.dll", "D3D12/d3d12SDKLayers.dll"}
MAC_ROOT = "Starfall.app/Contents/"
CPU_X64 = 0x01000007
CPU_ARM64 = 0x0100000C
PE_X64 = 0x8664
MACH_64 = 0xFEEDFACF
FAT_LAYOUTS = {
    b"\xca\xfe\xba\xbe": ">IIIII",
    b"\xca\xfe\xba\xbf": ">IIQQII",
    b"\xbe\xba\xfe\xca": "<IIIII",
    b"\xbf\xba\xfe\xca": "<IIQQII",
}
SIMULATION_FRAMES = 150
TRAIL_FRAMES = 16_500
TIMEOUT_SECONDS = 180
PROFILE = Path("Godot/app_userdata/Oracle Inc")
SOLO = "starfall_market.json"
PRIVATE_KEY = re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----")
EXCLUDED = (
    rb"(?:\.git/|\.codex/|docs/|tools/|tests/|scenes/boot/|"
    rb"prototype_3d/|room_3d/(?:\w*_)?check\w*\.|room_3d/(?:scenery_bench|lodge_preview)\.|"
    rb"export_credentials\.cfg|starfall_\w+\.(?:key|cfg|json)|\.env\b|"
    rb"STARFALL_(?:TOWN_SECRETS|DUNGEONS|NPC_LIVES|EVERYDAY|ADVENTURING))"
)
ZIP_LEAK = re.compile(rb"(?:^|/)" + EXCLUDED, re.I)
# Unencrypted PCK directory entries follow a little-endian path length.
# Scripts legitimately contain user://starfall_*.json string literals.
PACK_LEAK = re.compile(rb"(?:\x00|res://)" + EXCLUDED, re.I)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inventory(archive):
    names, seen = set(), set()
    for entry in archive.infolist():
        name = entry.filename
        parts = name.removesuffix("/").split("/")
        require(
            name == entry.orig_filename and "\\" not in name and ":" not in name
            and all(part and not part.endswith((" ", ".")) and not PureWindowsPath(part).is_reserved()
                    for part in parts),
            f"Unsafe ZIP path {name!r}",
        )
        canonical = name.rstrip("/").casefold()
        require(canonical not in seen, f"Duplicate ZIP path {name!r}")
        seen.add(canonical)
        kind = stat.S_IFMT(entry.external_attr >> 16)
        require(kind in (0, stat.S_IFDIR if entry.is_dir() else stat.S_IFREG),
                f"Unexpected link or special file {name!r}")
        if not entry.is_dir():
            require(not ZIP_LEAK.search(name.encode()), f"Unexpected private or development file {name}")
            names.add(name)
    require(GUIDES <= names, "Missing START HERE.txt or LICENSES.txt")
    for guide in GUIDES:
        text = archive.read(guide).decode("utf-8-sig")
        require(text.strip() and not PRIVATE_KEY.search(text.encode()), f"Empty or unsafe {guide}")
    require(archive.testzip() is None, "ZIP failed a CRC check")
    return names


def verify_pack(archive, name):
    pack = archive.read(name)
    require(pack.startswith(b"GDPC") and b"room_3d/room.tscn" in pack,
            f"Missing Starfall scene or invalid Godot pack in {name}")
    for resource in RUNTIME:
        require(f"room_3d/{resource}".encode() in pack, f"Missing {resource} in {name}")
    require(not PACK_LEAK.search(pack) and not PRIVATE_KEY.search(pack),
            f"Unexpected private or development content in {name}")


def verify_player_guide(archive, platform):
    guide = PLAYER_GUIDES[platform]
    require(archive.read(guide.name) == guide.read_bytes(), f"Changed {platform} player guide")
    return {guide.name}


def verify_mac(archive, *, version, suffix="", desktop=True):
    names = inventory(archive)
    docs = verify_player_guide(archive, "macOS") if desktop else set()
    require(all(name.startswith(MAC_ROOT) for name in names - GUIDES - docs), "Unexpected file outside Mac app")
    info = plistlib.loads(archive.read(MAC_ROOT + "Info.plist"))
    require(isinstance(info, dict) and info.get("CFBundlePackageType") == "APPL"
            and info.get("CFBundleIdentifier"), "Invalid macOS app metadata")
    verify_mac_info(info, version, suffix)
    print("PASS macOS bundle", info["CFBundleIdentifier"], version, "build", info["CFBundleVersion"])
    executable = info.get("CFBundleExecutable")
    require(isinstance(executable, str) and executable and "/" not in executable,
            "Invalid CFBundleExecutable")
    binary = MAC_ROOT + "MacOS/" + executable
    require(archive.getinfo(binary).external_attr >> 16 & stat.S_IXUSR, "Mac executable permission missing")
    data = archive.read(binary)
    layout = FAT_LAYOUTS.get(data[:4])
    require(layout is not None, "Expected a Universal Mach-O executable")
    count, = struct.unpack_from(layout[0] + "I", data, 4)
    cpus = set()
    for index in range(count):
        cpu, _, offset, size, *_ = struct.unpack_from(layout, data, 8 + index * struct.calcsize(layout))
        require(offset + size <= len(data) and size >= 32, "Truncated Mac executable slice")
        require(struct.unpack_from("<II", data, offset) == (MACH_64, cpu), "Wrong Mac slice header")
        cpus.add(cpu)
    require({CPU_X64, CPU_ARM64} <= cpus, "Missing Intel or Apple Silicon slice")
    packs = [name for name in names if name.startswith(MAC_ROOT + "Resources/") and name.endswith(".pck")]
    require(len(packs) == 1, "Expected one macOS resource pack")
    verify_pack(archive, packs[0])
    print("PASS macOS ZIP, Info.plist, executable bit, Intel and Apple Silicon slices, PCK and guides")
    print("Mac runtime and Gatekeeper checks still require a Mac.")
    return packs[0]


def extract_windows(archive, target, *, version, desktop=False):
    names = inventory(archive)
    # The isolated controller playtest has its own plain-text instructions.
    docs = verify_player_guide(archive, "Windows") if desktop else set()
    require(WINDOWS_FILES <= names, f"Missing Windows files {WINDOWS_FILES - names}")
    extras = names - WINDOWS_FILES - RENDER_DLLS - docs
    require(not extras, f"Unexpected Windows files {extras}")
    data = archive.read("Starfall.exe")
    require(data.startswith(b"MZ"), "Invalid Windows binary")
    offset, = struct.unpack_from("<I", data, 0x3C)
    require(struct.unpack_from("<4sH", data, offset) == (b"PE\x00\x00", PE_X64), "Expected Windows x64 PE")
    verify_windows_info(data, version)
    print("PASS Windows file, product and description", version)
    verify_pack(archive, "Starfall.pck")
    for name in names:
        archive.extract(name, target)
    print("PASS Windows ZIP, x64 executable, PCK and guides")


def isolated(root):
    roaming, local = root / "Roaming", root / "Local"
    roaming.mkdir(parents=True, exist_ok=True)
    local.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, APPDATA=str(roaming), LOCALAPPDATA=str(local))
    if os.name != "nt":
        env.update(HOME=str(root), XDG_DATA_HOME=str(roaming), XDG_CONFIG_HOME=str(local / "config"),
                   XDG_CACHE_HOME=str(local / "cache"), XDG_STATE_HOME=str(local / "state"))
    return env, roaming / PROFILE


def launch(command, root, env, mode):
    log = root / f"{mode}.log"
    frames = TRAIL_FRAMES if mode == "trails" else SIMULATION_FRAMES
    command = [*map(str, command), "--headless", "--log-file", str(log),
               "--fixed-fps", "60", "--quit-after", str(frames)]
    if mode == "trails":
        command.extend(["--", "--trails"])
    if mode in ("solo", "resume"):
        command.extend(["--", "--solo"])
    if mode == "seed":
        command.extend(["--", "--seed"])
    child = subprocess.run(command, cwd=root, env=env, timeout=TIMEOUT_SECONDS,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    output = child.stdout.decode(errors="replace")
    if log.is_file():
        output += "\n" + log.read_text(encoding="utf-8", errors="replace")
    errors = [line for line in output.splitlines() if "ERROR:" in line or "FATAL:" in line]
    require(child.returncode == 0 and not errors, f"{mode} failed ({child.returncode})\n"
            + ("\n".join(errors[:8]) if errors else output[-1200:]))
    return output


def compare_fields(before, after, label, coin_scale):
    # Each schema has its own version. New fields are welcome, but changing or
    # dropping an old player's value must be an explicit migration decision.
    if isinstance(before, list):
        require(isinstance(after, list) and len(after) == len(before), f"Changed list length at {label}")
        for i, value in enumerate(before):
            compare_fields(value, after[i], f"{label}[{i}]", coin_scale)
    elif isinstance(before, dict):
        require(isinstance(after, dict), f"Expected an object for {label}")
        for field, value in before.items():
            if field != "version":
                require(field in after, f"Lost {label}.{field}")
                # Old Coin had no fractions. Preserve its whole Gold value.
                expected = value * coin_scale if field == "coins" else value
                compare_fields(expected, after[field], f"{label}.{field}", coin_scale)
    elif (".habitats[" in label and label.endswith(".departed")) or (".living." in label and isinstance(before, float)):
        # Godot parses full-precision JSON timestamps to the adjacent double.
        require(type(after) in (int, float) and abs(before - after) < (1e-8 if ".living." in label else 1e-10),
                f"Changed {label} from {before} to {after}")
    elif ".habitats[" in label and (".start[" in label or ".drop[" in label):
        # These metres are stored as single-precision Vector2 components.
        require(type(after) in (int, float) and abs(before - after) < 0.00002, f"Moved {label} incorrectly")
    else:
        require(before == after and isinstance(before, bool) == isinstance(after, bool),
                f"Changed {label} from {before} to {after} during migration")


def migrate(root, old, packs, godot):
    root.mkdir(parents=True, exist_ok=True)
    with old.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
        require(digest in PREVIOUS, "Only use verified previous releases for this migration check")
        release, schemas = PREVIOUS[digest]
    previous = root / "previous.pck"
    with zipfile.ZipFile(old) as archive:
        previous.write_bytes(archive.read("Starfall.pck"))
    check_upgrade(root, [godot, "--main-pack", previous],
                  [(label, [godot, "--main-pack", pack]) for label, pack in packs], release, schemas)


def check_upgrade(root, previous, packs, release, schemas):
    env, profile = isolated(root)
    # Writers since 0.13.0 already count Copper. Apply the Coin conversion
    # only to the verified earlier writers.
    coin_scale = COPPER_PER_GOLD if release in {"0.11.1", "0.12.0"} else 1
    env["STARFALL_MIGRATION_PROFILE"] = str(profile)

    def run_pack(pack, mode):
        output = launch([*pack, "--script", MIGRATION_SCRIPT], root, env, mode)
        tag = "seed" if mode == "seed" else "read"
        require(f"MIGRATION {tag} OK" in output, f"Missing migration result for {pack}")
        return [json.loads((profile / name).read_text(encoding="utf-8")) for name in MIGRATION]

    writer = tuple(map(int, release.split(".")))
    originals = run_pack(previous, "seed")
    source_files = [(profile / name).read_bytes() for name in MIGRATION]
    require([data["version"] for data in originals] == schemas and len(originals[1]["players"]) == 4,
            "Unexpected old save versions or player count")
    if release in {"0.14.0", "0.15.0", "0.15.1", "0.16.0"}:
        originals[0]["street_point"][1] -= 540
        for guest in originals[1]["players"].values():
            point = guest["position"]
            if point[2] == -451:
                point[2] -= 540
            elif point[2] == -201:
                point[0] = 18 - point[0]
            elif point[2] == -282:
                point[0] += 69
    # In the two clearings only x moves. Compare every other field with the old
    # writer, including the two dropped items, alarm and return timers.
    if release == "0.16.0":
        for old in originals:
            require(len(old["habitats"]) == 2, "Expected both older habitats")
            for index, herd in enumerate(old["habitats"]):
                require(herd["toll"] and herd["members"][0]["drop"], "Incomplete habitat fixture")
                for unit in herd["members"]:
                    for pos in (unit["start"], unit["drop"]):
                        if pos:
                            pos[0] = 18 - pos[0] if index == 0 else 69 + pos[0]
    if writer >= (0, 16, 1):
        for old in originals:
            require(len(old["habitats"]) == 8 and all(group["toll"] for group in old["habitats"]),
                    "Expected the full Highroads survey")
    for label, pack in packs:
        for name, content in zip(MIGRATION, source_files):
            (profile / name).write_bytes(content)
        upgraded = run_pack(pack, label)
        for name, content, before, now in zip(MIGRATION, source_files, originals, upgraded):
            compare_fields(before, now, name, coin_scale)
            require((profile / (name + ".bak")).read_bytes() == content, "Previous checkpoint lost")
        require([data["version"] for data in upgraded] == [SOLO_SCHEMA, HOST_SCHEMA], "Unexpected save versions")
        if writer >= (0, 17, 0):
            require(all(world["living"]["rue"]["last_visit"] > 0 for world in upgraded),
                    "The previous timetable should retain Rue's visit")
        else:
            require(all(world["living"] == {} for world in upgraded), "Old profiles should start with a fresh timetable")
        guild_writer = writer >= (0, 19, 0)
        depth_writer = writer >= (0, 20, 0)
        for realm in upgraded:
            if writer >= (0, 21, 0):
                require(len(realm["homes"]) == 1, "Expected the original lease")
                key, lease = next(iter(realm["homes"].items()))
                hosted = "players" in realm
                require((key != "host") == hosted and lease["id"] == "primrose" and
                        lease["guests"] == ({"host": 2} if hosted else {}) and lease["credit"] == 60 and
                        lease["display"] == "print" and lease["layout"]["rush"] == [-9, 5, 2] and lease["previous"],
                        "Expected all keys, credit, furniture, undo and escrow")
            else:
                require(realm["homes"] == {}, "An older world should start with vacant cottages")
            wares = realm["wares"]
            if writer >= (0, 22, 0):
                shop = wares["accounts"][key]
                require(wares["keeper"] == key and wares["sign"] == 1 and shop["ready"] and
                        shop["stock"] == {"nuts": 1 if hosted else 2} and
                        shop["helpers"] == (["host"] if hosted else []), "Lost an open shop, helper, drying job or stock")
                if hosted:
                    buyer = next(g["story"] for g in realm["players"].values() if g["story"]["room_id"] == 2)
                    require(shop["sales"] == 1 and shop["earned"] == shop["log"][0]["amount"] == 8
                            and buyer["bag"]["nuts"] == 1 and buyer["coins"] == 11,
                            "Expected one guest payment and an uncollected receipt")
            else:
                require(not any(wares[k] for k in ("keeper", "until", "order", "sign", "accounts")) and
                        not any(wares["porter"].values()), "Earlier saves should start with an untouched shop")
            shafts = realm["depths"]["shafts"]
            require([s["floor"] for s in shafts] == [int(guild_writer)+int(depth_writer)] + [0] * 7,
                    "Only the habitat with three old defeats should open")
            if depth_writer:
                require(shafts[0]["bells"] == 1 and not shafts[0]["hp"][0], "Keep a partly solved second floor")
            require(not realm["depths"]["outfit"] and not realm["depths"]["runs"],
                    "Historical defeats cannot fast-forward a crew")
        for story in [upgraded[0], upgraded[1]["shared"],
                      *(record["story"] for record in upgraded[1]["players"].values())]:
            require(story["version"] == SOLO_SCHEMA, f"Wrong story version in {label}")
            if writer >= (0, 23, 1):
                require(story["checkout_day"] == 10 and story["appetite_clock"] == .375,
                        "Lost the Oak stay or the fractional meal timer")
                if story is upgraded[0]:
                    require(story["arrival"] == {"assisted": False, "welcomed": True},
                            "An old solo game lost its first-stay record")
                else:
                    require("arrival" not in story, "No solo arrival entitlements in hosted play")
            else:
                require("arrival" not in story and story["checkout_day"] == 0 and story["appetite_clock"] == 0,
                        "Older characters retain their stay without new solo entitlements")
            tin = story["guild"]["tin"]
            if writer >= (0, 18, 0):
                # compare_fields already checks custody per player.
                require(story["guild"]["member"] and tin["stage"] == 2 and tin["sender"] == "Riley",
                        "The old consignment is still on the way")
            else:
                require(tin == dict(posted=0, stage=0, sender="", receiver="", bake_at=0, loaves=0, role=0, paid=False),
                        "A migrated tin should begin unclaimed, with no prior rewards")
            book = story["guild"]["book"]
            if depth_writer and story["room_id"] < 2:
                require(story["finds"]["cleared"] == 1 and sum(story["finds"]["held"].values()) == 1,
                        "Keep the original unclaimed vault share")
            else:
                require(story["finds"] == {"held": {}, "best": 0, "cleared": 0}, "No inherited dungeon rewards")
            if guild_writer:
                require(book["counter"]["held"] == {"horn": 1} and book["admitted"] == 11,
                        "Keep the outstanding butcher order and admission date")
            else:
                require(not any(book[k] for k in ("admitted", "totals", "recent", "work", "filled"))
                        and not book["counter"]["held"] and not book["escort"]["who"],
                        "Unexpected new branch activity on an older profile")
            require(story["checkout_due"] is False, f"An earlier guest would lose their booking in {label}")
            # Previous Suncrest flour state was compared field by field, including
            # the difference between an unpaid order and its completed delivery.
            require(story["memories"] == {"contacts": {}, "incident": {}, "tray_day": 0},
                    "A guest inherited another person's history")
            if writer >= (0, 14, 0):
                require(story["flour"]["stage"] in (1, 2), f"Lost an existing order in {label}")
                continue
            require(story["flour"] == NEW_ORDER, f"Wrong initial flour state in {label}")
            if release == "0.13.0":
                # All other fields were compared against the writer above.
                continue
            require(story["satiety"] == 900
                    and story["horse"] == "" and story["box_slots"] == 12 and story["rest"] == 1440
                    and story["hungry_seconds"] == 0 and story["last_breakfast"] == 0
                    and story["apron"] == {"mine": [], "patches": []}
                    and not story["ward"]["charted"], f"Wrong new defaults in {label}")
        require(run_pack(pack, label + "-repeat") == upgraded, "A second load changed a checkpoint")
        print(f"PASS {label} data, {release} solo and four saved residents, backups and second load")


def smoke(root, command, label, user_dir=PROFILE):
    env, _ = isolated(root)
    profile = root / "Roaming" / user_dir
    save = profile / SOLO
    for mode in ("menu", "solo", "resume"):
        launch(command, root, env, mode)
        require((profile / "settings.cfg").is_file(), "Godot did not use the temporary profile")
        require(not (profile / "starfall_coop.json").exists(), "Unexpected co-op save")
        if mode == "menu":
            require(not save.exists(), "The menu started solo automatically")
        elif mode == "solo":
            first = json.loads(save.read_text(encoding="utf-8"))
            require(first["guild"]["tin"] == dict(posted=1, stage=0, sender="", receiver="", bake_at=0,
                                                   loaves=0, role=0, paid=False), "Missing the first guild notice")
            require(len(first["habitats"]) == 8 and all(len(group["members"]) == 3 for group in first["habitats"]),
                    "Expected four Bellhorn herds and four goblin camps in a new world")
            require({"rue", "paz", "bryn", "tess", "lark", "fenn"} <= first["living"].keys()
                    and not first["memories"]["contacts"], "Missing the new cast at registration")
            require(first["world"]["seed"] and first["bag"] == {} and first["evening"]["origin"] == ""
                    and first["coins"] == 5 * COPPER_PER_GOLD and first["version"] == SOLO_SCHEMA
                    and first["flour"] == NEW_ORDER and first["horse"] == "" and first["box_slots"] == 12 and first["rest"] == 1440
                    and first["satiety"] == 900 and first["chest"] == {} and first["homes"] == {}
                    and not first["wares"]["keeper"] and not first["wares"]["accounts"],
                    "Invalid initial register checkpoint")
            # Solo time pauses in the register. The input suite exercises the
            # button itself. Here supply its saved choice in the disposable
            # profile so the extracted game must resume play on launch.
            first["evening"]["origin"] = "later"
            save.write_text(json.dumps(first), encoding="utf-8")
        else:
            second = json.loads(save.read_text(encoding="utf-8"))
            compare_fields(first["habitats"], second["habitats"], "solo.habitats", 1)
            require(second["evening"] == first["evening"] and second["bag"] == first["bag"],
                    "The saved choice was lost or awarded supplies on resume")
            require(second["world"]["seed"] == first["world"]["seed"]
                    and second["world"]["seconds"] > first["world"]["seconds"],
                    "Relaunch did not continue the saved clock and forecast")
        print(f"PASS {label}, {mode}")


def trails(root, godot, pack, label):
    # External harness. All player actions, maps and collision come from this PCK.
    env, _ = isolated(root)
    script = Path(__file__).resolve().with_name("controller_start.gd")
    result = launch([godot, "--main-pack", pack, "--script", script], root, env, "trails")
    require("CONTROLLER START failures: 0" in result, result[-1200:])
    print("PASS", label, "pad from New Game to the yard, glade, camp and glade")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("windows_zip", type=Path)
    parser.add_argument("macos_zip", type=Path)
    parser.add_argument("--godot", type=Path, default=Path.home() / "Desktop/Godot_v4.7.2-stable_win64_console.exe")
    parser.add_argument("--previous", action="append", type=Path, help="Verified older Windows ZIP for save migrations")
    parser.add_argument("--party", action="store_true",
                        help="Run a mixed four-player session on Windows using both exported PCKs")
    args = parser.parse_args()
    try:
        require(os.name == "nt", "Windows is required to run the extracted game")
        godot = args.godot.resolve()
        version = project_version(ROOT)
        with tempfile.TemporaryDirectory(prefix="StarfallDesktop-") as temp:
            root = Path(temp).resolve()
            mac_pack = root / "macos.pck"
            with zipfile.ZipFile(args.macos_zip) as mac:
                mac_pack.write_bytes(mac.read(verify_mac(mac, version=version)))
            with zipfile.ZipFile(args.windows_zip) as windows:
                extract_windows(windows, root / "game", version=version, desktop=True)
            smoke(root / "windows", [root / "game/Starfall.exe"], "extracted Windows build")
            smoke(root / "mac", [godot, "--main-pack", mac_pack], "macOS game data in Windows Godot")
            trails(root / "StarfallChecks-glade-win", godot, root / "game/Starfall.pck", "Windows data")
            trails(root / "StarfallChecks-glade-mac", godot, mac_pack, "macOS data")
            previous = args.previous or [args.windows_zip.parent / name for name in PREVIOUS_NAMES]
            for index, old in enumerate(previous):
                if not args.previous and not old.is_file():
                    print("SKIP old-save migration, unavailable", old.name)
                    continue
                migrate(root / f"migration-{index}", old, [
                    ("Windows", root / "game/Starfall.pck"), ("macOS", mac_pack)
                ], godot)
            if args.party:
                runner = Path(__file__).resolve().parents[2] / "room_3d/party_check.mjs"
                print("Testing co-op across both release data packs in Windows Godot", flush=True)
                # The runner owns the ENet sockets, timeout and peer cleanup.
                for mode in ("--packs", "--wild-packs"):
                    result = subprocess.run(["node", runner, mode, root / "game/Starfall.pck",
                                             mac_pack, godot], cwd=root, check=False)
                    require(result.returncode == 0, f"Exported co-op test failed for {mode}")
    except (ValueError, KeyError, OSError, RuntimeError, struct.error, zipfile.BadZipFile,
            plistlib.InvalidFileException, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"FAIL {error}\n")


if __name__ == "__main__":
    main()
