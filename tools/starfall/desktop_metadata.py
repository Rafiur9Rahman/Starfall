"""Keep the staged presets, OS-visible release numbers and private profiles in step."""
import re
import struct
from pathlib import Path

BUNDLE_ID = "com.rafiur9rahman.starfall"
# A wrong flag would silently write a newer schema into an older playtest's profile.
PLAYTESTS = {
    "homes": ("0.21.0", 40, 29, 28),
    "trades": ("0.22.0", 41, 30, 29),
    "welcome": ("0.23.0", 41, 30, 29),
    "oak": ("0.23.1", 42, 31, 30),
    "combined": ("0.24.1", 44, 32, 31),
    "halls": ("0.24.0", 43, 32, 31),
}


def project_version(root):
    config = (Path(root) / "project.godot").read_text(encoding="utf-8")
    match = re.search(r'^config/version="(\d+\.\d+\.\d+)"$', config, re.M)
    if not match:
        raise ValueError("Expected a three-part Starfall version")
    return match[1]


def check_playtest(root, version, mode):
    def number(script, key):
        data = (root / "room_3d" / (script + ".gd")).read_text(encoding="utf-8")
        return int(re.search(rf"^const {key} := (\d+)$", data, re.M)[1])

    protocol = number("party", "PROTOCOL")
    for name, expected in PLAYTESTS.items():
        if version == expected[0] or name == mode:
            actual = (version, protocol, number("market_story", "VERSION"), number("party_save", "VERSION"))
            if name != mode or actual != expected:
                raise ValueError(f"--{name} requires the {expected[0]} checkout with "
                                 f"protocol, Story and hosted versions {expected[1:]}. "
                                 f"Got {actual} with {mode or 'another playtest'}.")
    return protocol


def mac_build(version):
    # Preserve the original pre-1.0 numbering (0.19.0 shipped as build 19).
    major, minor, patch = map(int, version.split("."))
    if minor >= 100:
        raise ValueError("Update the macOS build numbering before the 100th minor release")
    build = str(major * 100 + minor)
    return f"{build}.{patch}" if patch else build


def stamp_presets(stage):
    version = project_version(stage)
    presets = stage / "export_presets.cfg"
    data = presets.read_text(encoding="utf-8")
    for key, value in {
        "file_version": version + ".0",
        "product_version": version + ".0",
        "file_description": "Starfall " + version,
        "short_version": version,
        "version": mac_build(version),
    }.items():
        data, count = re.subn(rf'^application/{key}="[^"]*"$', f'application/{key}="{value}"', data, flags=re.M)
        if count != 1:
            raise ValueError(f"Expected one application/{key} in the desktop export presets")
    presets.write_text(data, encoding="utf-8")
    return version


def verify_mac_info(info, version, suffix):
    for field, value in {"CFBundleShortVersionString": version, "CFBundleVersion": mac_build(version),
                         "CFBundleIdentifier": BUNDLE_ID + suffix}.items():
        if info.get(field) != value:
            raise ValueError(f"Expected {field} {value}, found {info.get(field)}")


def verify_windows_info(data, version):
    # Godot writes one VS_VERSIONINFO in the PE resource section. Read both
    # VS_FIXEDFILEINFO and the Explorer strings inside that same block.
    key = "VS_VERSION_INFO\0".encode("utf-16-le")
    offset = data.rfind(key)
    if offset < 6:
        raise ValueError("Missing Windows version resource")
    start = offset - 6
    length, size, kind = struct.unpack_from("<HHH", data, start)
    fixed = (offset + len(key) + 3) & ~3
    if kind or size != 52 or start + length > len(data) or fixed + size > start + length:
        raise ValueError("Malformed Windows version resource")
    major, minor, patch = map(int, version.split("."))
    words = (major << 16 | minor, patch << 16)
    if struct.unpack_from("<6I", data, fixed) != (0xFEEF04BD, 0x10000, *words, *words):
        raise ValueError(f"Expected numeric Windows file and product versions {version}.0")
    for field, value in {"FileVersion": version + ".0", "ProductVersion": version + ".0",
                         "FileDescription": "Starfall " + version}.items():
        key = (field + "\0").encode("utf-16-le")
        pos = data.find(key, fixed + size, start + length)
        text = (value + "\0").encode("utf-16-le")
        begin = (pos + len(key) + 3) & ~3
        if pos < 0 or data[begin:begin + len(text)] != text or begin + len(text) > start + length:
            raise ValueError(f"Expected Windows {field} {value}")
