"""Offline fixtures for tools/pack_manual_release.py. Run with python -B."""
import hashlib
import json
import os
from pathlib import Path
import stat
import sys
import tempfile
import unittest
from unittest import mock
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import pack_manual_release as manual


class ManualRelease(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.flat = self.root / "flat"
        self.flat.mkdir()
        self.output = self.root / "dist" / "manual.zip"
        self.seal = self.root / "sealed-sha256.json"
        self.meta = {
            "id": "GeminiSilent", "version": "1.1.0", "has_pck": True,
            "has_dll": True, "affects_gameplay": False, "dependencies": [],
            "extra_pcks": ["GeminiSilentCards.pck", "GeminiSilentIcons.pck", "GeminiSilentText.pck"],
        }
        self.write_manifest(self.meta)
        # Header-only format fixtures. No game or Steam files are opened.
        for name in manual.FILES:
            if name != "GeminiSilent.json":
                magic = b"MZ" if name.endswith(".dll") else (
                    manual.PCK_HEADER if name.endswith(".pck") else b"\x89PNG\r\n\x1a\n")
                (self.flat / name).write_bytes(magic + name.encode("ascii"))
        self.hashes = {f"flat/{p.name}": hashlib.sha256(p.read_bytes()).hexdigest().upper()
                       for p in self.flat.iterdir()}

    def write_manifest(self, meta):
        (self.flat / "GeminiSilent.json").write_text(json.dumps(meta), encoding="utf-8")

    def build(self, **opts):
        return manual.pack(self.flat, self.output, "1.1.0", **opts)

    def test_layout_hash_readback_and_reproducibility(self):
        self.seal.write_text(json.dumps({**self.hashes, "staging/extra": "unused"}), encoding="utf-8")
        report = self.build()
        first = self.output.read_bytes()
        self.assertTrue(report["checked_seal"])
        self.assertEqual(report["archive_sha256"], hashlib.sha256(first).hexdigest())
        with zipfile.ZipFile(self.output) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual(archive.namelist(), ["GeminiSilent/" + key[5:] for key in sorted(self.hashes)])
            for entry in archive.infolist():
                name = entry.filename.split("/")[1]
                self.assertEqual(archive.read(entry), (self.flat / name).read_bytes())
                self.assertEqual(report["files"][name].upper(), self.hashes["flat/" + name])
                self.assertEqual(entry.date_time, manual.STAMP)
                self.assertEqual(entry.external_attr >> 16, stat.S_IFREG | 0o644)
        for path in self.flat.iterdir():
            os.utime(path, (1700000000, 1700000000))
        self.assertEqual(self.build(), report)
        self.output = self.root / "second.zip"
        self.assertEqual(self.build(), report)
        self.assertEqual(first, self.output.read_bytes())

    def test_different_existing_file_is_untouched(self):
        self.output.parent.mkdir()
        self.output.write_bytes(b"keep")
        with self.assertRaises(FileExistsError):
            self.build()
        self.assertEqual(self.output.read_bytes(), b"keep")
        self.assertEqual(list(self.output.parent.iterdir()), [self.output])

    def test_ambient_or_explicit_seal_must_match_all_seven(self):
        self.assertFalse(self.build()["checked_seal"])
        with self.assertRaises(FileNotFoundError):
            self.build(seal=self.seal)
        for data in ({}, {**self.hashes, "flat/x": "0"*64},
                     {**self.hashes, "flat/mod_image.png": "0"*64}):
            self.seal.write_text(json.dumps(data), encoding="utf-8")
            with self.assertRaises(ValueError):
                self.build()
        self.seal.write_text(json.dumps(self.hashes), encoding="utf-8")
        p = self.flat / "GeminiSilent.pck"
        p.write_bytes(p.read_bytes() + b"changed")
        with self.assertRaises(ValueError):
            self.build()

    def test_reject_missing_extra_misnamed_and_directory(self):
        extra = self.flat / ".hidden"
        extra.touch()
        with self.assertRaises(ValueError):
            self.build()
        extra.unlink()
        p = self.flat / "mod_image.png"
        p.rename(self.flat / "photo.png")
        with self.assertRaises(ValueError):
            self.build()
        (self.flat / "photo.png").unlink()
        with self.assertRaises(ValueError):
            self.build()
        p.mkdir()
        with self.assertRaises(ValueError):
            self.build()
        self.assertFalse(self.output.exists())

    def test_bad_headers_and_empty_entries(self):
        for name in manual.FILES:
            path = self.flat / name
            data = path.read_bytes()
            for invalid in (b"", b"version https://git-lfs.github.com/spec/v1"):
                path.write_bytes(invalid)
                with self.subTest(name=name, size=len(invalid)), self.assertRaises(ValueError):
                    self.build()
            path.write_bytes(data)

    def test_manifest_types_dependencies_order_and_version(self):
        for key, bad in (
            ("id", "GeminiSilentCards"), ("version", "1.1.1"), ("has_dll", 1),
            ("has_pck", False), ("affects_gameplay", 0), ("dependencies", ["BaseLib"]),
            ("dependencies", None), ("min_game_version", "0.115.0"),
            ("extra_pcks", self.meta["extra_pcks"][::-1]),
            ("extra_pcks", ["../x.pck"]), ("extra_pcks", []),
        ):
            self.write_manifest({**self.meta, key: bad})
            with self.subTest(key=key, bad=bad), self.assertRaises(ValueError):
                self.build()
        for key in self.meta:
            self.write_manifest({k: v for k, v in self.meta.items() if k != key})
            with self.subTest(missing=key), self.assertRaises(ValueError):
                self.build()
        for version in ("1.1", "1.1.0-beta", "1.1.00", "v1.1.0"):
            self.write_manifest({**self.meta, "version": version})
            with self.assertRaises(ValueError):
                manual.pack(self.flat, self.output, version)
        self.write_manifest({**self.meta, "ID": "GeminiSilent"})
        with self.assertRaises(ValueError):
            self.build()

    def test_steam_mod_and_input_destinations_never_created(self):
        for name in ("Steam", "sTeAmApPs", "SteamLibrary", "mods", "workshop", "userdata", "Slay the Spire 2"):
            target = self.root / name / "x.zip"
            with self.assertRaises(ValueError):
                manual.pack(self.flat, target, "1.1.0")
            self.assertFalse(target.parent.exists())
        for target in (self.flat / "x.zip", self.flat / "dist/x.zip", self.root / "x.tar"):
            with self.assertRaises(ValueError):
                manual.pack(self.flat, target, "1.1.0")
            self.assertFalse(target.exists())

    def test_input_and_output_symlinks(self):
        original = self.flat / "mod_image.png"
        saved = self.root / "original"
        original.rename(saved)
        self.output.parent.mkdir()
        try:
            original.symlink_to(saved)
            self.output.symlink_to(saved)
        except OSError:
            if os.name != "nt":
                raise
            # Non-elevated Windows may disallow creating symlinks. Simulate
            # those file modes and exercise a real junction in the next test.
            saved.rename(original)
            self.output.touch()
            real_lstat = Path.lstat
            for link in (original, self.output):
                def inspect(path):
                    if path == link:
                        return mock.Mock(st_mode=stat.S_IFLNK)
                    return real_lstat(path)
                with mock.patch.object(Path, "lstat", inspect), self.assertRaises(ValueError):
                    self.build()
            return
        with self.assertRaises(ValueError):
            self.build()
        original.unlink()
        saved.rename(original)
        with self.assertRaises(ValueError):
            self.build()

    def test_real_linked_parent(self):
        alias = self.root / "alias"
        if os.name == "nt":
            import _winapi
            _winapi.CreateJunction(str(self.flat), str(alias))
        else:
            alias.symlink_to(self.flat, target_is_directory=True)
        with self.assertRaises(ValueError):
            manual.pack(alias, self.root / "other.zip", "1.1.0")
        with self.assertRaises(ValueError):
            manual.pack(self.flat, alias / "tmp.zip", "1.1.0")
        self.assertFalse((self.flat / "tmp.zip").exists())

    def test_windows_reparse_component(self):
        original = Path.lstat

        def inspect(path):
            info = original(path)
            if path == self.flat:
                return mock.Mock(st_mode=info.st_mode, st_file_attributes=stat.FILE_ATTRIBUTE_REPARSE_POINT)
            return info

        with mock.patch.object(Path, "lstat", inspect), self.assertRaises(ValueError):
            self.build()

    def test_failed_readback_never_publishes(self):
        with mock.patch.object(manual, "verify_zip", side_effect=ValueError("changed")), self.assertRaises(ValueError):
            self.build()
        self.assertEqual(list(self.output.parent.iterdir()), [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
