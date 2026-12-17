"""Verify Starfall's own release ZIPs. Run on Windows with WINDOWS.zip MACOS.zip."""

import argparse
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
TIMEOUT_SECONDS = 60
PROFILE = Path("Godot/app_userdata/Oracle Inc")
SOLO = "starfall_market.json"
PRIVATE_KEY = re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----")
EXCLUDED = (
    rb"(?:\.git/|\.codex/|docs/|tools/|tests/|scenes/boot/|"
    rb"prototype_3d/|room_3d/(?:\w*_)?check\w*\.|room_3d/scenery_bench\.|"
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
    require(not PACK_LEAK.search(pack) and not PRIVATE_KEY.search(pack),
            f"Unexpected private or development content in {name}")


def verify_mac(archive):
    names = inventory(archive)
    require(all(name.startswith(MAC_ROOT) for name in names - GUIDES), "Unexpected file outside Mac app")
    info = plistlib.loads(archive.read(MAC_ROOT + "Info.plist"))
    require(isinstance(info, dict) and info.get("CFBundlePackageType") == "APPL"
            and info.get("CFBundleIdentifier"), "Invalid macOS app metadata")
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


def extract_windows(archive, target):
    names = inventory(archive)
    require(WINDOWS_FILES <= names, f"Missing Windows files {WINDOWS_FILES - names}")
    extras = names - WINDOWS_FILES - RENDER_DLLS
    require(not extras, f"Unexpected Windows files {extras}")
    data = archive.read("Starfall.exe")
    require(data.startswith(b"MZ"), "Invalid Windows binary")
    offset, = struct.unpack_from("<I", data, 0x3C)
    require(struct.unpack_from("<4sH", data, offset) == (b"PE\x00\x00", PE_X64), "Expected Windows x64 PE")
    verify_pack(archive, "Starfall.pck")
    for name in names:
        archive.extract(name, target)
    print("PASS Windows ZIP, x64 executable, PCK and guides")


def smoke_windows(root):
    app = root / "game"
    roaming = root / "Roaming"
    local = root / "Local"
    roaming.mkdir()
    local.mkdir()
    env = dict(os.environ, APPDATA=str(roaming), LOCALAPPDATA=str(local))
    profile = roaming / PROFILE
    save = profile / SOLO
    for mode in ("menu", "solo", "resume"):
        log = root / f"{mode}.log"
        command = [str(app / "Starfall.exe"), "--headless", "--log-file", str(log),
                   "--fixed-fps", "60", "--quit-after", str(SIMULATION_FRAMES)]
        if mode != "menu":
            command.extend(["--", "--solo"])
        child = subprocess.run(command, cwd=app, env=env, timeout=TIMEOUT_SECONDS,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               creationflags=subprocess.CREATE_NO_WINDOW)
        output = child.stdout.decode(errors="replace")
        if log.is_file():
            output += "\n" + log.read_text(encoding="utf-8", errors="replace")
        errors = [line for line in output.splitlines() if "ERROR:" in line or "FATAL:" in line]
        require(child.returncode == 0 and not errors, f"{mode} failed ({child.returncode})\n"
                + ("\n".join(errors[:8]) if errors else output[-1200:]))
        require((profile / "settings.cfg").is_file(), "Godot did not use the temporary profile")
        require(not (profile / "starfall_coop.json").exists(), "Unexpected co-op save")
        if mode == "menu":
            require(not save.exists(), "The menu started solo automatically")
        elif mode == "solo":
            first = json.loads(save.read_text(encoding="utf-8"))
            require(first["world"]["seed"] and "bag" in first, "Invalid initial solo checkpoint")
        else:
            second = json.loads(save.read_text(encoding="utf-8"))
            require(second["world"]["seed"] == first["world"]["seed"]
                    and second["world"]["seconds"] > first["world"]["seconds"],
                    "Relaunch did not continue the saved clock and forecast")
        print(f"PASS extracted Windows build, {mode}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("windows_zip", type=Path)
    parser.add_argument("macos_zip", type=Path)
    args = parser.parse_args()
    try:
        with zipfile.ZipFile(args.macos_zip) as mac:
            verify_mac(mac)
        with tempfile.TemporaryDirectory(prefix="StarfallDesktop-") as temp:
            root = Path(temp).resolve()
            with zipfile.ZipFile(args.windows_zip) as windows:
                extract_windows(windows, root / "game")
            require(os.name == "nt", "Windows is required to run the extracted game")
            smoke_windows(root)
    except (ValueError, KeyError, OSError, RuntimeError, struct.error, zipfile.BadZipFile,
            plistlib.InvalidFileException, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"FAIL {error}\n")


if __name__ == "__main__":
    main()
