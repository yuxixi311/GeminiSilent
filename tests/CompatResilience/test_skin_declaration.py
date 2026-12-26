import io
import json
from pathlib import Path
import runpy
import unittest


ROOT = Path(__file__).resolve().parents[2]
VERIFY = runpy.run_path(str(ROOT / "tools" / "verify_pck.py"))
DECLARATION = VERIFY["SKIN_DECLARATION"]


class Discovery(unittest.TestCase):
    def setUp(self):
        package = ROOT / "godot" / "GeminiSilent"
        self.data = json.loads((package / DECLARATION).read_bytes())
        self.assets = {p.relative_to(package).as_posix() for p in (package / "gemini_silent").rglob("*") if p.is_file()}

    def check(self, **fields):
        value = json.dumps({**self.data, **fields}).encode()
        VERIFY["verify_skin"](io.BytesIO(value), (0, len(value)), self.assets, 0, len(value))

    def test_actual_private_namespace_and_targets(self):
        self.check()

    def test_no_shared_root_wrong_owner_or_other_character(self):
        for changed in ({"id": "res://" + DECLARATION.lower()}, {"provider": "other"},
                        {"character": "regent"}, {"skeleton": self.data["director"]}):
            with self.subTest(changed=changed), self.assertRaises(ValueError):
                self.check(**changed)

    def test_incomplete_package(self):
        self.assets.remove(self.data["director"].removeprefix("res://"))
        with self.assertRaises(ValueError):
            self.check()
        for location in (None, (0, 0), (120, 400), (0, 5000)):
            with self.subTest(location=location), self.assertRaises(ValueError):
                VERIFY["verify_skin"](io.BytesIO(), location, self.assets, 0, 256)


if __name__ == "__main__":
    unittest.main()
