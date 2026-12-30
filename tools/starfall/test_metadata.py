"""Run with python -B tools/starfall/test_metadata.py on any development machine."""
from pathlib import Path
import shutil
import tempfile
import unittest

if __package__:
    from . import desktop_metadata as meta
else:
    import desktop_metadata as meta

ROOT = Path(__file__).resolve().parents[2]


class PackagingTests(unittest.TestCase):
    def test_checked_in_presets_match(self):
        with tempfile.TemporaryDirectory() as tmp:
            stage = Path(tmp)
            for name in ("project.godot", "export_presets.cfg"):
                shutil.copyfile(ROOT / name, stage / name)
            presets = stage / "export_presets.cfg"
            original = presets.read_text(encoding="utf-8")
            self.assertEqual(meta.stamp_presets(stage), meta.project_version(ROOT))
            self.assertEqual(presets.read_text(encoding="utf-8"), original)
            (stage / "project.godot").write_text('config/version="0.21.1"\n', encoding="utf-8")
            meta.stamp_presets(stage)
            data = presets.read_text(encoding="utf-8")
            self.assertEqual(data.count('"0.21.1.0"'), 2)
            self.assertIn('application/version="21.1"', data)
            self.assertIn('application/short_version="0.21.1"', data)

    def test_only_matching_profile_can_ship(self):
        for mode, expected in meta.PLAYTESTS.items():
            version, protocol, solo, host = expected
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as tmp:
                root = Path(tmp)
                game = root / "room_3d"
                game.mkdir()
                for file, key, value in (("party", "PROTOCOL", protocol), ("market_story", "VERSION", solo),
                                         ("party_save", "VERSION", host)):
                    (game / (file + ".gd")).write_text(f"const {key} := {value}\n", encoding="utf-8")
                self.assertEqual(meta.check_playtest(root, version, mode), protocol)
                for wrong in (None, *set(meta.PLAYTESTS).difference({mode})):
                    with self.assertRaises(ValueError):
                        meta.check_playtest(root, version, wrong)
                (game / "party_save.gd").write_text(f"const VERSION := {host+1}\n", encoding="utf-8")
                with self.assertRaises(ValueError):
                    meta.check_playtest(root, version, mode)

    def test_private_combined_profile(self):
        version = meta.project_version(ROOT)
        self.assertEqual(meta.check_playtest(ROOT, version, "combined"), 44)
        for older in ("halls", "oak", "welcome", None):
            with self.subTest(mode=older), self.assertRaises(ValueError):
                meta.check_playtest(ROOT, version, older)

    def test_bundle_id_and_versions(self):
        info = {"CFBundleShortVersionString": "0.22.0", "CFBundleVersion": "22",
                "CFBundleIdentifier": meta.BUNDLE_ID + ".trades22"}
        meta.verify_mac_info(info, "0.22.0", ".trades22")
        for field in info:
            with self.subTest(field=field), self.assertRaises(ValueError):
                meta.verify_mac_info({**info, field: "wrong"}, "0.22.0", ".trades22")
        with self.assertRaises(ValueError):
            meta.verify_windows_info(b"MZ", "0.22.0")


if __name__ == "__main__":
    unittest.main()
