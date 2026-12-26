"""WO-005 regular colorless catalogue; run directly with python -B."""
import csv
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CORE = ROOT / "godot/GeminiSilent/gemini_silent"
with (ROOT / "docs/batch-04-seal-cards.csv").open(encoding="utf-8-sig", newline="") as source:
    POOL = {row["card_key"]: row["牌类"] for row in csv.DictReader(source) if "无色" in row["范围"]}
CAT = json.loads((CORE / "data/card_action_routes.json").read_text(encoding="utf8"))
ROUTES = CAT["colorless_routes"]
CS = (ROOT / "src/GeminiSilent.Mod/Patches/CardActionPatch.cs").read_text(encoding="utf8")
ART = (CORE / "scripts/hakimi_colorless_scenes.gd").read_text(encoding="utf8")

class ColorlessContracts(unittest.TestCase):
    def test_separate_namespace_and_low_frequency_fallback(self):
        self.assertEqual((len(POOL), len(CAT["routes"]), len(CAT["aliases"])), (66, 92, 3))
        self.assertFalse(CAT["routes"].keys() & ROUTES.keys())
        self.assertFalse({"shockwave", "neutral_voyage", "shiv"} & ROUTES.keys())
        fallback = CS.split('return entry.ToLowerInvariant();', 1)[1].split('return "neutral_voyage";', 1)[0]
        shared = [k.lower() for k in re.findall(r'"([A-Z_]+)"', fallback)]
        self.assertIn('card.GetType().Assembly == typeof(Shockwave).Assembly', fallback)
        self.assertEqual((len(ROUTES), len(shared)), (39, 26))
        self.assertCountEqual([*ROUTES, *shared, "shockwave"], list(POOL))
        self.assertIn('if (card is Shockwave) return "shockwave";', CS)
        self.assertIn('return "neutral_voyage";', CS)

    def test_selected_pool_and_all_native_powers(self):
        self.assertTrue(set(ROUTES) <= set(POOL))
        self.assertGreaterEqual(len(ROUTES), 28)
        powers = {key for key, kind in POOL.items() if kind == "能力"}
        self.assertEqual(len(powers), 13)
        self.assertTrue(powers <= ROUTES.keys())

    def test_exact_managed_and_painter_catalogues(self):
        optin = CS.split('if (card is Shockwave) return "shockwave";', 1)[1].split('return entry.ToLowerInvariant();', 1)[0]
        self.assertEqual({k.lower() for k in re.findall(r'"([A-Z_]+)"', optin)}, set(ROUTES))
        self.assertIn('card.GetType().Assembly == typeof(Shockwave).Assembly', optin)
        keys = ART.split('const KEYS := ',1)[1].split('const GOLD',1)[0]
        self.assertEqual(set(json.loads(keys)), set(ROUTES))
        for key in ROUTES:
            self.assertRegex(ART, r'(?m)^\s*"'+key+r'":\s*$')

    def test_selection_flourishes_are_non_attacking_and_single_phase(self):
        before = CS.split("void BeforeCardPlayedPostfix(", 1)[1].split("var targetPositions", 1)[0]
        guard = before.rsplit("if (cardKey is", 1)[1].split(")", 1)[0]
        deferred = set(re.findall(r'"([a-z_]+)"', guard))
        self.assertEqual(deferred, {"secret_weapon", "secret_technique", "discovery", "purity", "thinking_ahead"})
        for key in deferred:
            self.assertFalse(ROUTES[key]["enemy_hit_allowed"])
            self.assertEqual(POOL[key], "技能")
        self.assertRegex(before, r"Picks\.AddOrUpdate\b[^;]+;\s*return;")
        finish = CS.split("void FinishPick(", 1)[1].split("nameof(Hook.AfterCardPlayed)", 1)[0]
        self.assertLess(finish.index("Picks.Remove(play)"), finish.index("PlayAction("))
        self.assertIn("IsCurrentLiveCombat(pick.Combat)", finish)
        self.assertIn("director.GetInstanceId() != pick.DirectorId", finish)
        self.assertNotIn(".Add(", finish)
        self.assertEqual(CS.count("FinishPick(cardPlay)"), 1)

    def test_native_pose_reuse_and_enemy_gate(self):
        existing = {e["anim"] for e in CAT["routes"].values()}
        for key, descriptor in ROUTES.items():
            with self.subTest(key=key):
                self.assertIn(descriptor["anim"], existing)
                self.assertEqual(descriptor["enemy_hit_allowed"], POOL[key] == "攻击")
                if POOL[key] != "攻击":
                    self.assertNotIn(descriptor["target_mode"], ["all_enemies","single_enemy"])

    def test_live_ally_anchors_only(self):
        self.assertEqual({key for key, v in ROUTES.items() if v["target_mode"]=="party_all"}, {"beacon_of_hope","rally"})
        self.assertEqual({key for key, v in ROUTES.items() if v["target_mode"]=="party_one"}, {"coordinate","believe_in_you"})
        self.assertIn("foreach (var ally in party.PlayerCreatures)", CS)
        self.assertIn("!ReferenceEquals(ally, target)", CS)
        self.assertIn("seat.GlobalPosition", CS)

if __name__ == "__main__":
    unittest.main(verbosity=2)
