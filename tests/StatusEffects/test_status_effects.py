"""Read-only integration checks. Run with Python 3.10+; no game or editor needed."""
import hashlib
import json
import math
import os
import re
import struct
import unittest
from itertools import pairwise
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "godot/GeminiSilent/gemini_silent"
PATCHES = ROOT / "src/GeminiSilent.Mod/Patches"
TURN_PREFIXES = tuple(f"turn{i}_" for i in range(4, 19)) + ("turn22_",)


def text(path):
    return path.read_text(encoding="utf-8-sig")


def constant(script, key):
    line = re.search(r"^const " + key + r"\s*:=\s*", script, re.MULTILINE)
    if not line:
        raise AssertionError(f"Missing constant {key}")
    payload = script[line.end():]
    if key == "POSE_FAMILIES":
        # The Godot constant allows a trailing comma before the closing brace.
        payload = re.sub(r",\s*}", "}", payload, count=1)
    return json.JSONDecoder().raw_decode(payload)[0]


def gd_function(source, name):
    """Top-level GDScript implementation, omitting comments and following declarations."""
    match = re.search(r"^func " + re.escape(name) + r"\([^\n]*\)[^\n]*:\s*\n"
                      r"((?:(?:[ \t]+[^\n]*|[ \t]*)\n)*)", source, re.M)
    if not match:
        raise AssertionError(f"Missing implementation: {name}")
    return "\n".join(line.partition("#")[0] for line in match[1].splitlines())


# Names and resource IDs are assembled deliberately: this denylist must not itself
# look like a resource consumer, even to a separate repository-wide literal search.
RETIRED_ART = (
    ("vfx_hd", "png", ("hakimi", "celestial", "accessories"), "bsk2w82", "anxujm"),
    ("vfx_hd", "png", ("vfx", "hd", "15", "sneaky", "barricade"), "dox3bk", "4n2330y"),
    ("vfx_hd", "png", ("vfx", "hd", "14", "abrasive", "thorn", "arc"), "bd10g5", "oxmeec4"),
    ("vfx_hd", "png", ("vfx", "hd", "14d", "crystal", "thorn", "b"), "b82sf65", "13e2pd"),
    ("shaders", "gdshader", ("hakimi", "celestial"), "cyd6ec", "0hq5xd8"),
    ("shaders", "gdshader", ("vfx", "glass", "serpent", "2d"), "bibd3o", "7jwcpao"),
    ("shaders", "gdshader", ("vfx", "ribbon", "25d"), "cg4l2b", "vploo3w"),
    ("shaders", "gdshader", ("vfx", "wraith", "outer", "ring"), "b8wg24", "ryg0l1m"),
    ("shaders", "gdshader", ("vfx", "wraith", "prism", "clone"), "c8rh6i", "dlbhlth"),
)


# Signed R2 inputs and their effective source-space crops (alpha >= 10). Render
# probes, not these source contracts, check footprint, grounding and occlusion.
R2_HD_ART = (
    ("hakimi_abrasive_briar_hd.png", (1024, 384),
     "1366D1446C8D041EB05373B258137DC5119BA8E757B7A4471C8551B1085442B5",
     "abrasive", "_rw_thorns", "BRIAR_HD", "BRIAR_REGION", (20, 54, 984, 275)),
    ("hakimi_sneaky_shadow_cat.png", (1024, 768),
     "77065E677A2C9A7E5D4E37D025A89F5BB44C311F25500C4E7A9C3C27D662805A",
     "sneaky", "_rw_sneaky", "SHADOW_CAT", "CAT_REGION", (20, 71, 984, 625)),
    ("hakimi_corrosive_wave_hd.png", (1024, 320),
     "5C0520DA85DA6CDEF865A329EBA3DF6F9E247F5FD3C999BA83A4A2654622C97C",
     "corrosive_wave", "_rw_corrosion", "CORROSIVE_HD", "WAVE_REGION", (20, 70, 984, 179)),
)


class StatusEffects(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rig = json.loads(text(ART / "skeleton/hakimi.spine-json"))
        cls.routes = json.loads(text(ART / "data/card_action_routes.json"))["routes"]
        cls.sky = text(ART / "scripts/hakimi_constellation.gd")
        cls.auras = text(ART / "scripts/hakimi_cinema_auras.gd")

    def test_rig(self):
        self.assertEqual(self.rig["skeleton"]["spine"], "4.2.43")
        self.assertEqual(len(self.rig["animations"]), 87)
        bones = {b["name"] for b in self.rig["bones"]}
        slots = {s["name"] for s in self.rig["slots"]}
        for key, clip in self.rig["animations"].items():
            self.assertFalse(set(clip.get("bones", {})) - bones, key)
            self.assertFalse(set(clip.get("slots", {})) - slots, key)
        for key in ("react_guard", "react_hit", "react_heavy", "react_critical"):
            self.assertFalse(self.rig["animations"][key].get("events"), key)

    def test_attack_poses(self):
        clips = self.rig["animations"]
        opening = {"strike_silent": "card_light_strike", "predator": "card_heavy_predator",
                   "skewer": "card_combo_skewer"}
        for card, name in opening.items():
            self.assertEqual(self.routes[card]["anim"], name)
            self.assertEqual(self.routes[card]["target_mode"], "single_enemy")
        for name in [*opening.values(), "card_combo_return", "card_combo_drive"]:
            pose = clips[name]
            self.assertTrue({"body_root", "hip", "chest", "head", "eye_l_lid", "eye_r_lid",
                             "arm_r_upper", "arm_l_upper", "hand_r", "hand_l"} <= pose["bones"].keys())
            events = ["rim_cyan_slash", "vfx_gpu_burst"]
            if name in ("card_light_strike", "card_heavy_predator"):
                events.insert(0, "vfx_ghost_snapshot")
            self.assertEqual([e["name"] for e in pose["events"]], events)
            self.assertTrue(pose["events"][-1]["string"].startswith("burst_starlight_prismatic|"))
            for key in ("vfx_back_speedlines", "vfx_smear_blade", "vfx_slash_hero",
                        "vfx_impact_ring", "vfx_star_burst"):
                self.assertIn(key, pose["bones"])
                timeline = pose["slots"][key]["attachment"]
                self.assertIsNone(timeline[0]["name"])
                self.assertIsNone(timeline[-1]["name"])
                self.assertTrue(any(frame["name"] for frame in timeline[1:-1]))

    def test_idle_contact_mesh(self):
        clip = self.rig["animations"]["idle_loop"]
        # Global thigh/knee mesh fix replaces idle-only band-aid deforms.
        self.assertNotIn("attachments", clip)
        slots = clip["slots"]
        for slot, expected in (
            ("head_face_base", "head_face_base"),
            ("face_micro_base", "face_micro_base"),
            ("hair_bangs_front", "hair_bangs_front"),
            ("hairpin_star_l", "hairpin_star_l"),
            ("mouth_rig", "action_smile"),
            ("brow_r", "action_brow_r"),
            ("brow_l", "action_brow_l"),
        ):
            self.assertEqual([f["name"] for f in slots[slot]["attachment"]], [expected])
        self.assertEqual(slots["face_micro_base"]["rgba"], [{"time": 0, "color": "ffffff00"}])
        for side in ("r", "l"):
            self.assertEqual(
                [f["name"] for f in slots[f"eye_{side}_lid_closed"]["attachment"]],
                [None, f"eye_{side}_lid_closed", None],
            )
            self.assertIn(f"eye_{side}_iris", clip["bones"])
            self.assertIn(f"eye_{side}_lid", clip["bones"])
        self.assertEqual([r["value"] for r in clip["bones"]["head"]["rotate"]], [1.6, -.4, 1.6])

    def test_active_guard_and_release(self):
        clips = self.rig["animations"]
        idle = clips["idle_loop"]["slots"]
        for card, name, length, events in (
            ("defend_silent", "card_defend", .88, [.14, .28, .28]),
            ("deflect", "card_deflect", 1.2, [.384, .528, .552]),
            ("shiv", "card_shiv", .66, [.18, .20]),
        ):
            self.assertEqual(self.routes[card]["anim"], name)
            clip = clips[name]
            self.assertEqual([f["time"] for f in clip["events"]], events)
            bones, slots = clip["bones"], clip["slots"]
            for part in ("torso_chest_bodice", "torso_waist_belt", "arm_r_upper",
                         "arm_l_forearm_sleeve", "head_face_base"):
                art = [f["name"] for f in slots[part]["attachment"]]
                self.assertEqual(art[0], idle[part]["attachment"][0]["name"])
                self.assertEqual(art[-1], art[0])
            self.assertEqual(bones["hand_r"]["translate"], bones["turn4_hem_r"]["translate"])
            if card != "shiv":
                # Guards turn the elbow across the chest independently.
                for part in ("arm_r_upper", "torso_chest_bodice", "torso_waist_belt"):
                    self.assertEqual(slots[part]["attachment"], idle[part]["attachment"])
                cuff = slots["arm_l_forearm_sleeve"]["attachment"]
                self.assertEqual([k["time"] for k in cuff], [0, .047, round(length - .079, 3)])
                self.assertEqual(cuff[1]["name"], "turn9_cuff_l")
                for part, key in (("leg_l_thigh", "turn9_lead"), ("leg_l_shin_sock", "turn9_sock_l"),
                                  ("earring_star_l", "earring_star_l"), ("shoe_r_bow", "shoe_r_bow")):
                    default = next(s.get("attachment") for s in self.rig["slots"] if s["name"] == part)
                    track = slots.get(part, {"attachment": [{"name": default}]})
                    self.assertEqual({k["name"] for k in track["attachment"]}, {key})
            for joint, kind in (("body_root", "translate"), ("hand_l", "rotate"),
                                ("hand_r", "rotate"), ("chest", "rotate")):
                keys = bones[joint][kind]
                self.assertEqual((keys[0]["time"], keys[-1]["time"]), (0, length))
                for field in ("value",) if kind == "rotate" else ("x", "y"):
                    self.assertEqual(keys[0][field], keys[-1][field])
            for bone, tracks in bones.items():
                for rows in tracks.values():
                    self.assertTrue(all(a["time"] < b["time"] for a, b in pairwise(rows)), bone)
        brace, slip = [clips[k]["bones"] for k in ("card_defend", "card_deflect")]
        self.assertGreater(max(f["x"] for f in brace["body_root"]["translate"]), 30)
        self.assertLess(min(f["x"] for f in slip["body_root"]["translate"]), -50)
        self.assertGreater(min(f["x"] for f in brace["vfx_shield_prism"]["translate"]), 300)
        shiv = clips["card_shiv"]["slots"]
        for slot, release in (("dagger_l", None), ("hand_l_swap", "hand_l_open_palm"),
                              ("hand_l_fingers_front", None)):
            keys = shiv[slot]["attachment"]
            self.assertEqual((keys[1]["time"], keys[1]["name"]), (.18, release))
            self.assertEqual((keys[2]["time"], keys[2]["name"]), (.381, keys[0]["name"]))

    def test_guard_crossing_releases_before_next_card(self):
        # At full brace the near elbow crosses the body. It must have
        # released well before the fast queue mixes in another attack.
        for key in ("card_defend", "card_deflect"):
            clip = self.rig["animations"][key]
            angles = clip["bones"]["arm_r_upper"]["rotate"]
            crossing = [f["value"] for f in angles if .16 <= f["time"] <= .27]
            # The handoff splits the bend between two joints. Check the
            # actual elbow position instead of demanding an unsafe rotation.
            self.assertLessEqual(max(crossing), 48)
            bone = next(b for b in self.rig["bones"] if b["name"] == "arm_r_forearm")
            forearm = clip["bones"]["arm_r_forearm"]
            offset = {k["time"]: k for k in forearm["translate"]}
            combined = []
            for k in angles:
                if .16 <= k["time"] <= .27:
                    move = offset[k["time"]]
                    x, y = bone["x"], bone["y"]
                    u, v = x + move["x"], y + move["y"]
                    self.assertAlmostEqual(math.hypot(u, v), math.hypot(x, y), places=3)
                    combined.append(k["value"] + math.degrees(math.atan2(x*v - y*u, x*u + y*v)))
            self.assertGreater(max(combined), 70 if key == "card_defend" else 60)
            self.assertLess(min(f["value"] for f in angles if .31 <= f["time"] <= .36), 15)
            self.assertLess(max(f["value"] for f in angles if .36 < f["time"] <= .55), 45)
            self.assertNotIn("react_guard", {e["name"] for e in clip["events"]})

    def test_active_block_overlay_scope(self):
        patch = text(PATCHES / "PowerBadgePatch.cs").split("class BlurBlockVfxPatch", 1)[1]
        self.assertIn("PresentationEnabled => EnableMod && ManagerAllowsSkin",
                      text(PATCHES.parent / "GeminiSilentConfig.cs"))
        for condition in ('path != "vfx/vfx_block"', "!GeminiSilentConfig.PresentationEnabled",
                          "!GeminiSilentConfig.EnableCardDirector", "!GeminiSilentConfig.EnableSkeleton",
                          "!CreatureVisualsPatch.IsLocalSilentOwner(target.Player)",
                          '!director.Call("is_card_action_locked")', 'animation != "card_deflect"',
                          'animation is "card_backflip_star" or "card_defend"'):
            self.assertIn(condition, patch)
        self.assertIn('shield.SceneFilePath != "res://scenes/vfx/vfx_block.tscn"', patch)
        self.assertIn("parent.GetChildCount() != index + 1", patch)
        self.assertNotIn("QueueFree", patch)

    def test_weighted_attack_parts(self):
        rig = self.rig
        atlas = text(ART / "skeleton/hakimi.atlas").splitlines()
        skin = rig["skins"][0]["attachments"]
        bones = rig["bones"]
        accents = {i for i,b in enumerate(bones) if b["name"].startswith("action_")}
        self.assertEqual(len(accents), 13)
        used = set()
        for slot, attachments in skin.items():
            for key, mesh in attachments.items():
                if not key.startswith(("action_",) + TURN_PREFIXES) or ((key.startswith("turn4_") or key == "turn9_frill") and "type" not in mesh):
                    continue
                self.assertIn(mesh["path"], atlas, slot)
                self.assertEqual(mesh["type"], "mesh")
                n = len(mesh["uvs"]) // 2
                self.assertTrue(all(0 <= uv <= 1 for uv in mesh["uvs"]))
                self.assertTrue(all(0 <= j < n for j in mesh["triangles"]))
                stream = iter(mesh["vertices"])
                for _ in range(n):
                    total = 0
                    for _ in range(next(stream)):
                        index = next(stream)
                        self.assertIn(index, range(len(bones)))
                        used.add(index)
                        next(stream)
                        next(stream)
                        w = next(stream)
                        if key == "turn9_midriff":
                            # Top and bottom rails each have one zero-weight endpoint.
                            self.assertGreaterEqual(w, 0)
                        else:
                            self.assertGreater(w, 0)
                        total += w
                    self.assertAlmostEqual(total, 1, delta=0.0002)
                self.assertIsNone(next(stream, None))
        self.assertLessEqual(accents, used)

    def test_strike_isolation(self):
        moves = {"card_light_strike", "card_heavy_predator", "card_combo_skewer",
                 "card_combo_return", "card_combo_drive"}
        shared_face_actions = {
            "action_brow_r", "action_brow_l",
            "action_eye_r_lash_open", "action_eye_l_lash_open",
            "action_smile", "action_laugh", "action_teeth",
        }
        for name, clip in self.rig["animations"].items():
            for slot, tracks in clip.get("slots", {}).items():
                for frame in tracks.get("attachment", []):
                    item = frame.get("name") or ""
                    if item.startswith("action_"):
                        if item not in shared_face_actions:
                            self.assertIn(name, moves)
                        self.assertIn(item, self.rig["skins"][0]["attachments"][slot])
            if name not in moves:
                continue
            bone = clip["bones"]
            for k in ("action_tip_r", "action_tip_l", "action_jaw", "action_tail_curl"):
                self.assertIn(k, bone)
            for foot in ("ik_foot_l", "ik_foot_r"):
                xy = bone[foot]["translate"]
                if foot == "ik_foot_r" and name in ("card_combo_skewer", "card_combo_return"):
                    self.assertTrue(all(row["y"] == row["x"] == 0 for row in xy))
                else:
                    self.assertTrue(any(row["y"] > 1 for row in xy))
                self.assertEqual((xy[-1]["x"], xy[-1]["y"]), (0,0))
            for side, cuff, grip in (("r", "cuff_r", "knuckle"), ("l", "trail_l", "palm")):
                sleeve = "arm_" + side + "_forearm_sleeve"
                fingers = "hand_" + side + "_fingers_front"
                for slot, key in [(sleeve, cuff), (fingers, grip)]:
                    frames = clip["slots"][slot]["attachment"]
                    expected = [("turn9_" if key == cuff else "turn4_") + key] * 2
                    if key == cuff and (side == "r" or name not in ("card_combo_skewer", "card_combo_drive")):
                        expected[1:1] = ["turn9_trail_r" if side == "r" else "turn9_cuff_l", expected[0]]
                        if side == "r" and name == "card_heavy_predator":
                            expected[1:2] = ["turn15_cuff", "turn17_bell", "turn15_cuff"]
                    self.assertGreater(frames[-1]["time"], 0.425)
                    self.assertEqual([f["name"] for f in frames], expected)
                    self.assertEqual(frames[0]["time"], 0)
                    self.assertTrue(all(a["time"] < b["time"] for a, b in pairwise(frames)))

    def test_return_to_guard_uses_the_same_clothes(self):
        clips = self.rig["animations"]
        turns = {"card_light_strike", "card_heavy_predator", "card_combo_skewer",
                 "card_combo_return", "card_combo_drive"}
        self.assertTrue(turns <= clips.keys())
        for key, clip in clips.items():
            for slot in ("torso_chest_bodice", "torso_waist_belt", "arm_r_upper"):
                guard = clips["idle_loop"]["slots"][slot]["attachment"]
                keys = clip["slots"][slot]["attachment"]
                self.assertEqual(keys[0], guard[0], (key, slot))
                self.assertEqual(keys[-1]["name"], guard[0]["name"], (key, slot))
                if key not in turns:
                    self.assertEqual(keys, guard, (key, slot))
        for key in ("card_wear_tracking", "card_wear_accuracy"):
            sleeve = clips[key]["slots"]["arm_r_forearm_sleeve"]["attachment"]
            self.assertEqual(sleeve, [{"name": "sleeve_palm", "time": 0}])
        for key in ("card_wear_blur", "card_wear_burst"):
            sleeve = clips[key]["slots"]["arm_r_forearm_sleeve"]["attachment"]
            self.assertEqual(sleeve, [{"name": "turn22_elbow_palm", "time": 0}])

    def test_cuff_extends_at_elbow_only(self):
        slot = "arm_r_forearm_sleeve"
        pieces = self.rig["skins"][0]["attachments"][slot]
        palm, lining = pieces["sleeve_palm"], pieces["turn22_elbow_palm"]
        for key in ("path", "width", "height", "uvs", "triangles"):
            self.assertEqual(palm[key], lining[key])
        changed = 0
        source, result = iter(palm["vertices"]), iter(lining["vertices"])
        for count in source:
            self.assertEqual(count, next(result))
            for _ in range(count):
                bone, x, y, weight = (next(source) for _ in range(4))
                target, u, v, w = (next(result) for _ in range(4))
                self.assertEqual(self.rig["bones"][bone]["name"], "arm_r_forearm")
                self.assertEqual((bone, weight), (target, w))
                if y <= -32 or x <= -40:
                    self.assertEqual((x, y), (u, v))
                elif (x, y) != (u, v):
                    changed += 1
        self.assertEqual(list(result), [])
        self.assertGreater(changed, 0)
        for name in (
            "card_brew_snakebite", "card_brew_bouncing_flask",
            "card_brew_accelerant", "card_brew_bubble_bubble",
            "card_wear_blur", "card_wear_burst",
            "card_wear_phantom_blades", "card_wear_serpent_form",
            "card_adrenaline", "card_grand_finale", "card_neutralize",
            "card_backflip", "card_assassinate", "card_murder",
            "card_the_hunt", "card_leading_strike", "card_fan_of_knives",
            "card_burst", "card_leg_sweep", "card_nightmare",
            "card_suppress", "card_survivor", "card_acrobatics", "react_heavy",
        ):
            keys = self.rig["animations"][name]["slots"][slot]["attachment"]
            self.assertIn("turn22_elbow_palm", [k["name"] for k in keys])

    def test_poison_handoff_keeps_body_draw_indices(self):
        slots = self.rig["slots"]
        names = [s["name"] for s in slots]
        empty = "vfx_blade_back_01"
        star = "star_orb_left"
        self.assertFalse(slots[names.index(empty)].get("attachment"))
        for clip in self.rig["animations"].values():
            self.assertFalse(any(key.get("name") for key in
                                 clip.get("slots", {}).get(empty, {}).get("attachment", [])))

        def order(record):
            indices = names.copy()
            for move in record["offsets"]:
                i = names.index(move["slot"]) + move["offset"]
                self.assertTrue(0 <= i < len(names))
                indices[i] = move["slot"]
            self.assertCountEqual(indices, names)
            return indices

        idle = order(self.rig["animations"]["idle_loop"]["drawOrder"][0])
        for name in ("card_brew_poisoned_stab", "card_brew_deadly_poison"):
            with self.subTest(name=name):
                early, late = self.rig["animations"][name]["drawOrder"]
                self.assertEqual((early["time"], late["time"]), (0, 0.15))
                initial = order(early)
                self.assertEqual(order(late), idle)
                changed = [a for a, b in zip(initial, idle) if a != b]
                self.assertCountEqual(changed, [star, empty])
                self.assertLess(initial.index("star_orb_right"), initial.index(star))
                self.assertLess(initial.index(star), initial.index("hair_back_lower_l"))

    def test_backflip_has_an_independent_sky(self):
        gd = text(ART / "scripts/hakimi_constellation_opening.gd")
        sky = gd[gd.index("# R22 sky"):gd.index("func _passage()")]
        for required in ("_sky_reach()", "_sky_cloud(true)", "_sky_cloud(false)", "_sky_grains()"):
            self.assertIn(required, sky)
        self.assertNotRegex(sky, r"NIGHT|mantle|load\(|draw_texture")

    def test_turn_views(self):
        skins = self.rig["skins"][0]["attachments"]
        setup = {slot["name"]: self.rig["animations"]["idle_loop"]["slots"].get(
            slot["name"], {"attachment": [{"name": slot.get("attachment")}]}
        )["attachment"][0]["name"] for slot in self.rig["slots"]}
        core_attacks = (
            "card_light_strike", "card_heavy_predator",
            "card_combo_skewer", "card_combo_return", "card_combo_drive",
        )
        shared_idle_slots = {
            "arm_r_upper", "torso_chest_bodice", "torso_waist_belt",
            "ear_cat_r", "ear_cat_l", "hair_bun_r", "ahoge",
            "hair_back_main", "hair_side_lock_near", "hair_side_lock_far",
            "leg_r_thigh", "leg_l_thigh", "leg_r_shin_sock", "leg_l_shin_sock",
            "pelvis_skirt_ruffle", "skirt_front_apron", "tail_cat_full",
        }
        bite = self.rig["animations"]["card_brew_snakebite"]
        self.assertEqual(bite["drawOrder"], self.rig["animations"]["idle_loop"]["drawOrder"])
        self.assertIn("turn4_socket_l", bite["bones"])
        for side in ("l", "r"):
            self.assertEqual(bite["slots"]["dagger_" + side]["attachment"],
                             [{"time": 0, "name": "dagger_" + side}])
            self.assertEqual(bite["slots"]["hand_" + side + "_swap"]["attachment"],
                             [{"time": 0.0, "name": None}])
        variants = constant(text(ART / "scripts/hakimi_director.gd"), "POSE_FAMILIES")
        for name, clip in self.rig["animations"].items():
            slots = clip.get("slots", {})
            # Unified 87/87 continuous System 1 face & crown invariant: zero cel-swaps or sticker snaps!
            self.assertEqual([k["name"] for k in slots["head_face_base"]["attachment"]], ["head_face_base"], name)
            self.assertEqual([k["name"] for k in slots["face_micro_base"]["attachment"]], ["face_micro_base"], name)
            self.assertEqual(slots["face_micro_base"].get("rgba"), [{"time": 0, "color": "ffffff00"}], name)
            self.assertEqual([k["name"] for k in slots["face_native_expr"]["attachment"]], [None], name)
            self.assertEqual([k["name"] for k in slots["hair_bangs_front"]["attachment"]], ["hair_bangs_front"], name)
            self.assertEqual([k["name"] for k in slots["hairpin_star_l"]["attachment"]], ["hairpin_star_l"], name)
            for side in ("r", "l"):
                cl = slots.get(f"eye_{side}_lid_closed", {}).get("attachment", [])
                lid_sc = clip.get("bones", {}).get(f"eye_{side}_lid", {}).get("scale", [])
                prev_closed = False
                open_t = None
                for fr in cl:
                    is_closed = bool(fr.get("name"))
                    if is_closed and not prev_closed:
                        before = [k for k in lid_sc if k["time"] <= fr["time"] + 0.001]
                        self.assertLessEqual(before[-1]["y"] if before else 1.0, 0.35, (name, side, fr["time"]))
                        open_t = fr["time"]
                    elif not is_closed and prev_closed and open_t is not None:
                        self.assertLessEqual(fr["time"] - open_t, 0.42, (name, side, open_t))
                        open_t = None
                    prev_closed = is_closed
                # Enforce strict anime aesthetic & proportion bounds across all 87 animations
                xlo, xhi, ylo, yhi = (-0.45, 3.65, -1.25, 1.85) if side == "r" else (-0.65, 2.95, -1.25, 1.65)
                for fr in clip.get("bones", {}).get(f"eye_{side}_iris", {}).get("translate", []):
                    self.assertTrue(xlo <= fr["x"] <= xhi and ylo <= fr["y"] <= yhi, (name, side, fr))
                for fr in clip.get("bones", {}).get(f"eye_{side}_iris", {}).get("scale", []):
                    self.assertTrue(0.925 <= fr["x"] <= 1.035 and 0.925 <= fr["y"] <= 1.035, (name, side, fr))
                for fr in clip.get("bones", {}).get(f"eye_{side}_lid", {}).get("scale", []):
                    self.assertLessEqual(fr["y"], 1.03, (name, side, fr))
                for fr in clip.get("bones", {}).get(f"brow_{side}", {}).get("translate", []):
                    self.assertTrue(-1.70 <= fr["x"] <= 1.70 and -1.20 <= fr["y"] <= 2.60, (name, side, fr))
                for fr in clip.get("bones", {}).get(f"brow_{side}", {}).get("rotate", []):
                    self.assertTrue(-6.25 <= fr["value"] <= 6.25, (name, side, fr))
            # Zero solo far-eye (eye_l) winks across all 87 animations (prevents lopsided 3/4 face!)
            cl_r = {round(fr["time"], 2) for fr in slots.get("eye_r_lid_closed", {}).get("attachment", []) if fr.get("name")}
            cl_l = {round(fr["time"], 2) for fr in slots.get("eye_l_lid_closed", {}).get("attachment", []) if fr.get("name")}
            self.assertTrue(cl_l <= cl_r, (name, cl_l, cl_r))
            for slot, tracks in slots.items():
                for key in tracks.get("attachment", []):
                    art = key.get("name") or ""
                    self.assertFalse(art.startswith(("turn5_", "turn6_", "turn8_", "expr_")), (name, slot, art))
                    self.assertNotEqual(art, "turn7_pin", (name, slot, art))
                    if art == "turn22_elbow_palm":
                        self.assertIn(name, {
                            "card_brew_bouncing_flask", "card_brew_snakebite",
                            "card_brew_accelerant", "card_brew_bubble_bubble",
                            "card_wear_blur", "card_wear_burst",
                            "card_wear_phantom_blades", "card_wear_serpent_form",
                            "card_adrenaline", "card_grand_finale", "card_neutralize",
                            "card_backflip", "card_assassinate", "card_murder",
                            "card_the_hunt", "card_leading_strike", "card_fan_of_knives",
                            "card_burst", "card_leg_sweep", "card_nightmare",
                            "card_suppress", "card_survivor", "card_acrobatics", "react_heavy",
                        })
                        self.assertEqual(slot, "arm_r_forearm_sleeve")
                        self.assertIn(art, skins[slot])
                        continue
                    if art.startswith(TURN_PREFIXES):
                        if slot in shared_idle_slots and art == setup[slot]:
                            self.assertIn(art, skins[slot])
                            continue
                        if name == "card_brew_snakebite":
                            self.assertIn(slot, {
                                "arm_l_upper", "arm_l_forearm_sleeve", "tail_cat_full",
                                "leg_l_thigh", "leg_r_thigh", "skirt_front_apron",
                                "leg_l_shin_sock", "leg_r_shin_sock", "pelvis_skirt_ruffle",
                            })
                            idle = self.rig["animations"]["idle_loop"]
                            self.assertEqual(tracks["attachment"], [idle["slots"][slot]["attachment"][0]])
                            self.assertIn(art, skins[slot])
                            continue
                        self.assertIn(name, {
                            *core_attacks, "idle_loop", "card_defend", "card_deflect", "card_shiv",
                            *variants,
                            "card_backflip_star", "card_brew_deadly_poison", "card_brew_poisoned_stab", "card_brew_haze",
                        })
                        self.assertIn(art, skins[slot])
            if name not in core_attacks:
                continue
            self.assertIsNone(slots["neck"]["attachment"][0]["name"])
            self.assertEqual(slots["torso_chest_bodice"]["attachment"][0]["name"], "turn11_guard")
            self.assertEqual(slots["arm_r_upper"]["attachment"][0]["name"], "turn11_guard_r")
            bones = clip["bones"]
            wrist = bones["hand_r"]["translate"]
            self.assertEqual(wrist, bones["turn4_hem_r"]["translate"])
            reach = [((k["x"] + 29.344)**2 + (k["y"] - 36.679)**2)**.5 for k in wrist]
            # The counter-arm is shown in profile at full extension only
            # in Predator. All other clips keep the foreshortened wrist.
            # The lateral sleeve now reveals the grip with a shorter reach.
            target = 136.7 if name == "card_heavy_predator" else 80
            self.assertAlmostEqual(max(reach), target, delta=.1)
            if name == "card_heavy_predator":
                extended = [f["time"] for f, length in zip(wrist, reach) if length > 120]
                self.assertTrue(extended and all(.124 <= t < .317 for t in extended))
            self.assertAlmostEqual(reach[-1], 53.1, delta=.1)
            self.assertEqual((wrist[-1]["x"], wrist[-1]["y"]), (2.37, -5.96))
            stop = clip["drawOrder"][-1]["time"]
            self.assertGreater(stop, .425)
            self.assertEqual([0, stop], [f["time"] for f in clip["drawOrder"]])
            self.assertEqual(clip["drawOrder"][-1]["offsets"], self.rig["animations"]["idle_loop"]["drawOrder"][0]["offsets"])
            for side in "rl":
                self.assertEqual(slots[f"brow_{side}"]["attachment"], [{"time": 0.0, "name": f"action_brow_{side}"}])
            self.assertTrue(all(f["name"] in {"action_smile", "action_laugh", "action_teeth"} for f in slots["mouth_rig"]["attachment"]))
            for side in "rl":
                link = clip["bones"]["turn4_socket_" + side]
                # The guard has its own elbow position. Check the scale at
                # both handoffs and check the shorter reach during the attack.
                active = [key for key in link["scale"] if .05 <= key["time"] <= .425]
                self.assertGreater(len(active), 30)
                profile = name == "card_heavy_predator" and side == "l"
                for sample in link["scale"]:
                    x, y, t = sample["x"], sample["y"], sample["time"]
                    if profile and .079 < t < .41:
                        # The forward socket follows the displaced elbow.
                        # Verify the paired correction and the original base range.
                        self.assertTrue(1 <= y <= 1.08 and x < 1.79)
                        x -= 9 * (y - 1)
                    else:
                        self.assertEqual(y, 1)
                    self.assertTrue(0.8 < x < (1.25 if .05 <= t <= .425 else 1.53))
                if profile:
                    self.assertGreater(min(k["x"] for k in active if .18 <= k["time"] <= .21), 1.75)
                angles = [frame["value"] for frame in link["rotate"]]
                self.assertTrue(all(abs(x - y) < 90 for x, y in pairwise(angles)))
            for bone, tracks in clip["bones"].items():
                for rows in tracks.values():
                    self.assertTrue(all(a["time"] < b["time"] for a, b in pairwise(rows)), bone)

    def test_attack_cloth_and_crown(self):
        clips = self.rig["animations"]
        skin = self.rig["skins"][0]["attachments"]
        idle = clips["idle_loop"]["slots"]
        shared = {"hair_back_main": "turn7_mane", "hair_bun_r": "turn7_knot",
                  "hair_back_lower_l": None, "tail_cat_full": "turn7_tail",
                  "arm_r_forearm_sleeve": "turn9_cuff_r", "hand_r_back": None,
                  "hand_r_fingers_front": "turn4_knuckle", "hand_l_fingers_front": "turn4_palm"}
        for slot, key in {**shared, "arm_r_upper": "turn11_guard_r"}.items():
            self.assertEqual(idle[slot]["attachment"], [{"time": 0, "name": key}])
        self.assertEqual(skin["arm_r_upper"]["turn11_guard_r"]["path"], "turn11_guard")
        setup = {s["name"]: s.get("attachment") for s in self.rig["slots"]}
        for name in ("card_light_strike", "card_heavy_predator", "card_combo_skewer",
                     "card_combo_return", "card_combo_drive"):
            slots = clips[name]["slots"]
            stop = clips[name]["drawOrder"][-1]["time"]
            for slot, art in {**shared, "arm_r_upper": "turn11_guard_r", "ear_cat_l": "turn7_far",
                              "ear_cat_r": "turn7_ear", "ahoge": "turn7_curl"}.items():
                rest = idle[slot]["attachment"][0]["name"] if slot in idle else setup[slot]
                keys = slots[slot]["attachment"]
                if slot == "arm_r_upper":
                    self.assertEqual([(k["time"], k["name"]) for k in keys],
                                     [(k["time"], k["name"] + "_r")
                                      for k in slots["torso_chest_bodice"]["attachment"]])
                    keys = [keys[0], keys[-1]]
                elif slot == "arm_r_forearm_sleeve":
                    opening = ["turn9_trail_r"]
                    if name == "card_heavy_predator":
                        opening = ["turn15_cuff", "turn17_bell", "turn15_cuff"]
                    self.assertEqual([k["name"] for k in keys], [art, *opening, art, rest])
                    keys = [keys[0], keys[-1]]
                self.assertEqual(keys,
                                 [{"time": 0, "name": art}, {"time": stop, "name": rest}])
            self.assertEqual(slots["hairpin_star_l"]["attachment"], [{"time": 0, "name": "hairpin_star_l"}])
        # Lower edges of both ears stay on the skull as the ear tips flex.
        for side, key in (("r", "turn7_ear"), ("l", "turn7_far")):
            part = skin["ear_cat_" + side][key]
            stream = iter(part["vertices"])
            for v in part["uvs"][1::2]:
                weights = {}
                for _ in range(next(stream)):
                    joint, _, _, w = (next(stream) for _ in range(4))
                    weights[self.rig["bones"][joint]["name"]] = w
                if v == 1:
                    self.assertGreater(weights["head"], 0.60)
                if v == 0:
                    self.assertGreater(weights["action_tip_" + side], 0.90)

    def test_guard_and_load(self):
        clips = self.rig["animations"]
        rest = clips["idle_loop"]
        self.assertEqual(
            [k["name"] for k in rest["slots"]["head_face_base"]["attachment"]],
            ["head_face_base"],
        )
        self.assertEqual(
            [k["name"] for k in rest["slots"]["face_micro_base"]["attachment"]],
            ["face_micro_base"],
        )
        poses = {name: track["attachment"][0]["name"] for name, track in rest["slots"].items()}
        for side in "rl":
            self.assertEqual(poses["arm_" + side + "_upper"], "turn11_guard_r" if side == "r" else "turn10_stretch_l")
            self.assertEqual(poses["arm_" + side + "_forearm_sleeve"], "turn9_cuff_r" if side == "r" else "turn9_trail_l")
        for name in ("card_light_strike", "card_heavy_predator", "card_combo_skewer",
                     "card_combo_return", "card_combo_drive"):
            clip = clips[name]
            for slot in ("arm_l_upper", "arm_r_upper", "head_face_base", "hairpin_star_l",
                         "hair_side_lock_near", "hair_side_lock_far", "torso_waist_belt",
                         "skirt_front_apron", "leg_l_thigh", "leg_r_thigh"):
                self.assertEqual(clip["slots"][slot]["attachment"][-1]["name"], poses[slot])
            for part in ("arm_r_upper", "arm_r_forearm", "arm_l_upper", "arm_l_forearm",
                         "hand_r", "dagger_r", "hand_l", "dagger_l", "head",
                         "turn4_hem_r", "turn4_waist", "turn4_pleat"):
                for channel in rest["bones"][part].keys() & clip["bones"][part].keys():
                    end = rest["bones"][part][channel][-1]
                    for prop in end.keys() - {"time", "curve"}:
                        attack = clip["bones"][part][channel]
                        self.assertAlmostEqual(attack[-1][prop], end[prop], places=3, msg=part)
                        if name not in ("card_combo_return", "card_combo_drive"):
                            self.assertAlmostEqual(attack[0][prop], end[prop], places=3, msg=part)
            for side in "rl":
                for part in ("thenar", "clavicle", "fold", "fall", "quad"):
                    keys = clip["bones"]["turn4_" + part + "_" + side]["translate"]
                    self.assertGreater(len({(r["x"], r["y"]) for r in keys}), 5, (name, part))

    def test_blade_direction_during_contact(self):
        # This is a projection check on the authored rotation channels.
        # The atlas tip points up 37 degrees before bone transforms.
        # The builder uses Bezier handles at one and two thirds of each span.
        def rotation(track, t):
            a, b = next((a, b) for a, b in pairwise(track) if a["time"] <= t < b["time"])
            x = (t - a["time"]) / (b["time"] - a["time"])
            y = 1 - x
            return (y**3 * a["value"] + 3 * y**2 * x * a["curve"][1]
                    + 3 * y * x**2 * a["curve"][3] + x**3 * b["value"])

        def blade(name, t):
            bones = self.rig["animations"]["card_" + name]["bones"]
            path = ("hip", "spine_lower", "chest", "arm_l_upper", "arm_l_forearm", "hand_l", "dagger_l")
            return 37 + sum(rotation(bones[k]["rotate"], t) for k in path)

        for ms in range(150, 181, 5):
            t = ms / 1000
            self.assertLess(blade("heavy_predator", t), -28)
            self.assertLess(abs(blade("combo_drive", t)), 10)
        self.assertGreater(blade("light_strike", .18), 35)

    def test_probe_and_finish(self):
        for beat in ("skewer", "return", "drive"):
            clip = self.rig["animations"]["card_combo_" + beat]
            self.assertEqual([k["name"] for k in clip["slots"]["head_face_base"]["attachment"]], ["head_face_base"])
            self.assertEqual([k["name"] for k in clip["slots"]["face_micro_base"]["attachment"]], ["face_micro_base"])
            self.assertGreater(len(clip["bones"]["eye_r_lid"]["scale"]), 5)
        def step(track):
            legs = self.rig["animations"]["card_combo_" + track]["bones"]
            return max(k["x"] for k in legs["ik_foot_l"]["translate"])
        self.assertGreater(step("skewer"), 0)
        self.assertLessEqual(step("skewer") * 4, step("drive"))
        self.assertEqual(step("return"), step("skewer"))
        self.assertGreater(step("drive") - step("skewer"), 80)

    def test_lunge_plant_and_forearm(self):
        keys = {"turn12_femur", "turn12_patella", "turn12_pleat"}
        for name, clip in self.rig["animations"].items():
            expected = {"card_heavy_predator": {"turn12_femur", "turn12_patella"},
                        "card_combo_drive": {"turn12_pleat"}}.get(name, set())
            self.assertEqual(keys.intersection(clip.get("bones", {})), expected)
            for bone in expected:
                for track, frames in clip["bones"][bone].items():
                    rest = 1 if track == "scale" else 0
                    for f in (frames[0], frames[-1]):
                        self.assertEqual((f["x"], f["y"]), (rest, rest))
        predator = self.rig["animations"]["card_heavy_predator"]
        for slot, suffix in (("torso_chest_bodice", ""), ("torso_waist_belt", "_belt"),
                             ("arm_r_upper", "_r")):
            frames = predator["slots"][slot]["attachment"]
            self.assertEqual([(a["time"], b["time"]) for a, b in pairwise(frames)
                              if a["name"] == "turn12_dive" + suffix], [(.155, .244)])
            self.assertEqual([(a["name"], a["time"], b["time"]) for a, b in pairwise(frames)
                              if a["name"].startswith(("turn14_", "turn15_", "turn16_", "turn18_"))],
                             [("turn18_bank" + suffix, .120, .155),
                              ("turn18_wheel" + suffix, .244, .273),
                              ("turn14_roll" + suffix, .273, .290),
                              ("turn15_press" + suffix, .290, .308),
                              ("turn15_open" + suffix, .308, .337),
                              ("turn14_rise" + suffix, .337, .374),
                              ("turn16_draw" + suffix, .374, .394),
                              ("turn16_settle" + suffix, .394, .424)])
        step = predator["bones"]["ik_foot_l"]["translate"]
        planted = [k for k in step if .143 <= k["time"] <= .31]
        self.assertGreaterEqual(len(planted), 2)
        self.assertEqual({(k["x"], k["y"]) for k in planted}, {(305, -33)})

    def test_predator_knee_sleeve_and_reset(self):
        skin = self.rig["skins"][0]["attachments"]
        for slot, art, texture, start, end in (
            ("leg_l_thigh", "turn13_lunge", "turn10_lunge", .125, .302),
            ("arm_r_forearm_sleeve", "turn17_bell", "turn17_bell", .133, .287),
            ("ribbon_starry_r", "turn14_stream_r", "ribbon_starry_r", 0, .932),
        ):
            self.assertEqual(skin[slot][art]["path"], texture)
            windows = []
            for name, clip in self.rig["animations"].items():
                frames = clip.get("slots", {}).get(slot, {}).get("attachment", [])
                if frames:
                    self.assertNotEqual(frames[-1].get("name"), art)
                windows.extend((name, a["time"], b["time"]) for a, b in pairwise(frames)
                               if a.get("name") == art)
            self.assertEqual(windows, [("card_heavy_predator", start, end)])
        bones = self.rig["animations"]["card_heavy_predator"]["bones"]
        self.assertEqual(bones["turn4_hem_r"]["translate"], bones["hand_r"]["translate"])
        for bone in ("leg_l_thigh", "potion_flask_hip", "turn14_sash"):
            path = bones[bone]["translate"]
            self.assertTrue(any(abs(k["x"]) > 10 for k in path))
            for frame in (path[0], path[-1]):
                self.assertEqual((frame["x"], frame["y"]), (0, 0))

    def test_predator_sleeve_projection(self):
        slot = "arm_r_forearm_sleeve"
        clip = self.rig["animations"]["card_heavy_predator"]
        frames = clip["slots"][slot]["attachment"]
        self.assertEqual([(a["time"], b["time"]) for a, b in pairwise(frames)
                          if a["name"] == "turn15_cuff"], [(.084, .133), (.287, .52)])
        mesh = self.rig["skins"][0]["attachments"][slot]["turn17_bell"]
        self.assertEqual((mesh["width"], mesh["height"]), (1774, 887))
        bones = self.rig["bones"]
        stream = iter(mesh["vertices"])
        for u in mesh["uvs"][::2]:
            joints = set()
            for _ in range(next(stream)):
                joints.add(bones[next(stream)]["name"])
                next(stream), next(stream), next(stream)
            if u == 0:
                self.assertEqual(joints, {"arm_r_forearm"})
            elif u == 1:
                self.assertEqual(joints, {"turn4_hem_r"})
            elif u < .94:
                self.assertEqual(joints, {"arm_r_forearm", "turn4_hem_r"})

    def test_predator_recovery(self):
        clip = self.rig["animations"]["card_heavy_predator"]
        for key in ("turn15_scapula", "turn15_sternum"):
            keys = clip["bones"][key]["translate"]
            self.assertEqual([(k["x"], k["y"]) for k in (keys[0], keys[-1])], [(0, 0), (0, 0)])
            self.assertTrue(any(k["x"] and k["y"] for k in keys))
            self.assertEqual([n for n, a in self.rig["animations"].items() if key in a.get("bones", {})],
                             ["card_heavy_predator"])
        slots = clip["slots"]
        # At 60 Hz each new plate must be seen, including on either side
        # of the source clock's floating-point rounding boundary.
        for tick, view in ((8, "turn18_bank"), (9, "turn18_bank"), (10, "turn12_dive"),
                           (14, "turn12_dive"), (15, "turn18_wheel"), (16, "turn18_wheel"),
                           (17, "turn14_roll"), (18, "turn15_press"), (19, "turn15_open"), (20, "turn15_open"),
                           (22, "turn14_rise"), (23, "turn16_draw"), (24, "turn16_settle"),
                           (25, "turn16_settle"), (26, "turn11_guard")):
            for drift in (-.0001, 0, .0001):
                for slot, suffix in (("arm_r_upper", "_r"), ("torso_chest_bodice", ""),
                                     ("torso_waist_belt", "_belt"), ("arm_r_forearm_sleeve", None)):
                    frame = [k for k in slots[slot]["attachment"] if k["time"] <= tick / 60 + drift][-1]
                    cuff = "turn17_bell" if tick <= 17 else "turn15_cuff"
                    self.assertEqual(frame["name"], view + suffix if suffix is not None else cuff)

    def test_predator_shoulder_and_return_pages(self):
        rig = self.rig
        skin = rig["skins"][0]["attachments"]
        expected = {("arm_r_upper", "_r"), ("torso_chest_bodice", ""),
                    ("torso_waist_belt", "_belt")}
        for key in ("turn16_draw", "turn16_settle"):
            users = set()
            for slot, suffix in expected:
                mesh = skin[slot][key + suffix]
                self.assertEqual(mesh["path"], key)
                self.assertEqual((mesh["width"], mesh["height"]), (768, 1024))
                stream = iter(mesh["vertices"])
                joints = set()
                for _ in mesh["uvs"][::2]:
                    total = 0
                    for _ in range(next(stream)):
                        joints.add(rig["bones"][next(stream)]["name"])
                        _x, _y, weight = next(stream), next(stream), next(stream)
                        self.assertGreater(weight, 0)
                        total += weight
                    self.assertAlmostEqual(total, 1, delta=0.000004)
                self.assertIsNone(next(stream, None))
                self.assertTrue(joints <= {"turn15_sternum", "arm_r_upper", "hip", "turn15_scapula"})
                if slot == "arm_r_upper":
                    self.assertEqual("turn15_scapula" in joints, key == "turn16_settle")
                for name, clip in rig["animations"].items():
                    keys = clip.get("slots", {}).get(slot, {}).get("attachment", [])
                    if any(frame.get("name") == key + suffix for frame in keys):
                        users.add(name)
            self.assertEqual(users, {"card_heavy_predator"})

    def test_projection_and_costume(self):
        rig = self.rig
        skin = rig["skins"][0]["attachments"]
        setup = {s["name"]: s.get("attachment") for s in rig["slots"]}
        bones = [b["name"] for b in rig["bones"]]
        active = ("idle_loop", "card_shiv", "card_light_strike", "card_heavy_predator",
                  "card_combo_skewer", "card_combo_return", "card_combo_drive")
        for side, art in (("r", "support"), ("l", "lead")):
            # The R thigh carries the star strap. The shoe and the separate
            # bow use original art, independent of the source image's pose.
            thigh = "leg_" + side + "_thigh"
            sock = "leg_" + side + "_shin_sock"
            mesh = skin[thigh]["turn9_" + art]
            self.assertEqual(mesh["path"], "turn9_" + art)
            points = iter(mesh["vertices"])
            blends = 0
            for _ in mesh["uvs"][::2]:
                joints = {bones[next(points)]: tuple(next(points) for _ in range(3))
                          for _ in range(next(points))}
                blends += thigh in joints and "leg_" + side + "_shin" in joints
            self.assertGreaterEqual(blends, 60)
            cuff = skin[sock]["turn9_sock_" + side]
            original = skin[sock][sock]
            for part in ("uvs", "vertices"):
                if side == "r":
                    self.assertEqual(cuff[part], original[part])
                else:
                    self.assertNotEqual(cuff[part], original[part])
            self.assertEqual(cuff["path"], sock)
            self.assertTrue(0 < len(cuff["triangles"]) < len(original["triangles"]))
            if side == "l":
                variants = {"turn9_lead": "turn9_sock_l", "turn13_lunge": "turn14_sock_l",
                            "turn10_lunge": "turn14_drive_l"}
                for name in variants.values():
                    current = skin[sock][name]
                    self.assertEqual(current["path"], sock)
                    self.assertEqual(current["triangles"], cuff["triangles"])
                    rows = iter(current["vertices"])
                    base = iter(original["vertices"])
                    for i, (u, v) in enumerate(zip(original["uvs"][::2], original["uvs"][1::2])):
                        links = [tuple(next(rows) for _ in range(4)) for _ in range(next(rows))]
                        prev = [tuple(next(base) for _ in range(4)) for _ in range(next(base))]
                        self.assertEqual([p[::3] for p in links], [p[::3] for p in prev])
                        if v != .4375:
                            self.assertEqual(current["uvs"][2*i:2*i+2], [u, v])
                        if v < .4375 or v >= .75:
                            self.assertEqual(links, prev)
                for name in active:
                    slots = rig["animations"][name]["slots"]
                    self.assertEqual([(k["time"], k["name"]) for k in slots[sock]["attachment"]],
                                     [(k["time"], variants[k["name"]]) for k in slots[thigh]["attachment"]])
        self.assertEqual(skin["vfx_ground_shadow"]["turn9_ground"]["path"], "vfx_ground_shadow")
        views = set()
        for name in active:
            slots = rig["animations"][name]["slots"]
            views.update(k["name"] for k in slots["torso_chest_bodice"]["attachment"])
            for slot in ("shoe_r_bow", "foot_l_shoe", "foot_r_shoe", "earring_star_l"):
                self.assertEqual(setup[slot], slot)
                for f in slots.get(slot, {}).get("attachment", []):
                    self.assertEqual(f["name"], slot)
            for slot, key in (("leg_r_thigh", "support"), ("vfx_ground_shadow", "ground")):
                self.assertEqual({f["name"] for f in slots[slot]["attachment"]}, {"turn9_" + key})
            self.assertEqual([(k["time"], k["name"] + "_belt")
                              for k in slots["torso_chest_bodice"]["attachment"]],
                             [(k["time"], k["name"]) for k in slots["torso_waist_belt"]["attachment"]])
            lead = [f["name"] for f in slots["leg_l_thigh"]["attachment"]]
            if name in ("card_heavy_predator", "card_combo_drive"):
                bent = "turn13_lunge" if name == "card_heavy_predator" else "turn10_lunge"
                self.assertEqual(lead, ["turn9_lead", bent, "turn9_lead", "turn9_lead"])
            else:
                self.assertEqual(set(lead), {"turn9_lead"})
        self.assertEqual(views, {"turn11_guard", "turn11_lift", "turn11_coil", "turn11_dive", "turn12_dive",
                                 "turn18_bank", "turn18_wheel", "turn14_roll", "turn14_rise", "turn15_press", "turn15_open", "turn16_draw", "turn16_settle"})
        def vertices(view, slot, suffix):
            mesh = skin[slot][view + suffix]
            self.assertEqual(mesh["path"], view)
            stream = iter(mesh["vertices"])
            return {uv: tuple(next(stream) for _ in range(4 * next(stream)))
                    for uv in zip(mesh["uvs"][::2], mesh["uvs"][1::2])}

        for view in views:
            # One continuous painting crosses three slots. Its tint must
            # stay identical at the seams throughout the shoulder turn.
            tints = {skin[slot][view + suffix].get("color", "ffffffff")
                     for slot, suffix in (("arm_r_upper", "_r"), ("torso_chest_bodice", ""),
                                          ("torso_waist_belt", "_belt"))}
            expected = {"turn12_dive": "fff1eaff", "turn15_press": "fff8f4ff"}
            self.assertEqual(tints, {expected.get(view, "ffffffff")})
            chest = vertices(view, "torso_chest_bodice", "")
            arm = vertices(view, "arm_r_upper", "_r")
            belt = vertices(view, "torso_waist_belt", "_belt")
            nx, ny, cut_x, cut_y = (36, 24, 15, 11) if view == "turn12_dive" else (24, 24, 7, 18)
            if view in ("turn18_bank", "turn18_wheel", "turn14_roll", "turn14_rise", "turn15_press", "turn15_open", "turn16_draw", "turn16_settle"):
                split = 16 if view in ("turn18_bank", "turn18_wheel") else 20
                nx, ny, cut_x, cut_y = 24, 32, 9, split
            self.assertEqual(len(chest.keys() | arm.keys() | belt.keys()), (nx + 1) * (ny + 1))
            for a, b, count in ((chest, arm, cut_y + 1), (arm, belt, cut_x + 1),
                                (chest, belt, nx - cut_x + 1)):
                common = a.keys() & b.keys()
                self.assertEqual(len(common), count)
                for uv in common:
                    self.assertEqual(a[uv], b[uv])
        self.assertEqual(skin["pelvis_skirt_ruffle"]["turn9_frill"]["type"], "mesh")
        for clip in ("card_heavy_predator", "card_combo_drive"):
            shifts = rig["animations"][clip]["bones"]["arm_r_forearm"]["translate"]
            self.assertTrue(all(k["x"] == k["y"] == 0 for k in (shifts[0], shifts[-1])))
            self.assertLessEqual(min(k["x"] for k in shifts), -10)
        leg = skin["leg_l_thigh"]
        for part in ("vertices", "triangles"):
            self.assertEqual(leg["turn9_lead"][part], leg["turn10_lunge"][part])
        self.assertNotEqual(leg["turn9_lead"]["uvs"], leg["turn10_lunge"]["uvs"])

        # In a four-hit Skewer the player mixes drive back into return.
        # At zero track time Spine can still display the previous attachment.
        drive = rig["animations"]["card_combo_drive"]["slots"]
        back = rig["animations"]["card_combo_return"]["slots"]
        for key in ("torso_chest_bodice", "arm_r_upper", "arm_r_forearm_sleeve"):
            before = [k["name"] for k in drive[key]["attachment"] if k["time"] <= .330]
            self.assertEqual(before[-1], back[key]["attachment"][0]["name"])
        self.assertEqual(skin["arm_r_forearm_sleeve"]["turn9_trail_r"]["path"],
                         skin["arm_l_forearm_sleeve"]["turn9_cuff_l"]["path"])

    def test_turn_atlas(self):
        base = ART / "skeleton"
        used = set()
        for row in self.rig["skins"][0]["attachments"].values():
            for item in row.values():
                if item.get("path", "").startswith(TURN_PREFIXES):
                    used.add(item["path"])
        declared = set()
        pages = text(base / "hakimi.atlas").strip().split("\n\n")
        for page in pages:
            filename = page.splitlines()[0]
            if filename not in {f"hakimi_{part}.png" for part in ("yaw", "axis", "locks", "grip", "link", "form", "weave", "crest", "mane", "paired", "blink", "brace", "cinch", "flex", "pivot", "lunge", "meridian", "scapula", "arc", "crescent", "uncoil", "bell", "pivoting", "recover", "mantle", "cascade")}:
                continue
            width, height = struct.unpack(">II", (base / filename).read_bytes()[16:24])
            self.assertIn(f"size: {width}, {height}", page)
            self.assertIn("process/premult_alpha=false", text(base / (filename + ".import")))
            for art, x, y, w, h in re.findall(r"(turn(?:[4-9]|1[0-8])_\w+)\n +bounds: (\d+), (\d+), (\d+), (\d+)", page):
                self.assertLessEqual(int(x) + int(w), width)
                self.assertLessEqual(int(y) + int(h), height)
                self.assertNotIn(art, declared)
                declared.add(art)
        self.assertEqual(len(declared), 84)
        self.assertEqual(used, declared)



    def test_routes(self):
        self.assertEqual(len(self.routes), 92)
        for card, route in self.routes.items():
            self.assertIn(route["anim"], self.rig["animations"], card)
        for prefix, cards in (
            ("card_wear_", "tracking well_laid_plans blur burst accuracy phantom_blades serpent_form"),
            ("card_brew_", "poisoned_stab deadly_poison bouncing_flask bubble_bubble haze snakebite accelerant"),
        ):
            for card in cards.split():
                route = self.routes[card]
                self.assertEqual(route["anim"], prefix + card)
                attack = prefix == "card_brew_" and card != "accelerant"
                self.assertIs(route["enemy_hit_allowed"], attack)
                self.assertEqual(route["target_mode"] == "none", not attack)

    def test_flip_catches_and_exit(self):
        clip = self.rig["animations"]["card_backflip_star"]
        slots = clip["slots"]
        self.assertEqual(clip["events"], [
            {"time": .32, "name": "rim_gold_ward"},
            {"time": .65, "name": "rim_gold_ward"},
        ])
        turn = clip["bones"]["body_root"]["rotate"]
        self.assertEqual(turn[-1]["value"] - turn[0]["value"], 360)
        self.assertTrue(all(a["value"] <= b["value"] for a, b in pairwise(turn)))
        for i, catch in enumerate((.386, .497), start=1):
            name = f"vfx_card_0{i}"
            keys = slots[name]["attachment"]
            self.assertEqual([k["name"] for k in keys], [None, "vfx2_star_card_blue_gold", None])
            self.assertAlmostEqual(keys[1]["time"], catch - .015)
            self.assertEqual(keys[2]["time"], .805)
            self.assertTrue(any(k["time"] == catch for k in clip["bones"][name]["translate"]))
            self.assertTrue(slots[name]["rgba"][-1]["color"].endswith("00"))

    def test_venom_poses_keep_one_flask(self):
        expressions = set()
        for key, transfer in (("deadly_poison", [.126, 1.047]), ("haze", [.142, 1.103]), ("poisoned_stab", [])):
            clip = self.rig["animations"]["card_brew_" + key]
            slot = clip["slots"]
            hand = slot["potion_flask_hand"]["attachment"]
            hip = slot["potion_flask_nebula"]["attachment"]
            self.assertEqual([k["time"] for k in hand], [0, *transfer])
            self.assertEqual([k["time"] for k in hip], [0, *transfer])
            for i, (a, b) in enumerate(zip(hand, hip, strict=True)):
                self.assertEqual(a["name"], "potion_flask_nebula" if i == 1 else None)
                self.assertEqual(b["name"], None if i == 1 else "potion_flask_nebula")
            head = [k["name"] for k in slot["head_face_base"]["attachment"]]
            self.assertEqual(head, ["head_face_base"])
            sig = (
                tuple(k["name"] for k in slot["mouth_rig"]["attachment"]),
                tuple(round(k["y"], 3) for k in clip["bones"]["eye_r_lid"]["scale"]),
            )
            expressions.add(sig)
        self.assertEqual(len(expressions), 3)

    def test_acting_variants(self):
        director = text(ART / "scripts/hakimi_director.gd")
        families = constant(director, "POSE_FAMILIES")
        expected = {"card_" + key: row["anim"] for key, row in self.routes.items()
                    if row["anim"] in ("card_defend", "card_shiv") and key not in ("defend_silent", "shiv")}
        self.assertEqual(families, expected)
        clips = self.rig["animations"]
        poses = set()
        for name, family in families.items():
            clip, source = clips[name], clips[family]
            self.assertEqual(clip["events"], source["events"])
            self.assertEqual(clip["drawOrder"], source["drawOrder"])
            for bone, axis in (("body_root", "translate"), ("arm_l_upper", "rotate"), ("hand_r", "rotate")):
                motion = clip["bones"][bone][axis]
                reference = source["bones"][bone][axis]
                self.assertNotEqual(motion, reference)
                for k in (-1, 0):
                    for field in ("time", "x", "y", "value"):
                        self.assertAlmostEqual(motion[k].get(field, 0), reference[k].get(field, 0), places=3)
            poses.add(json.dumps(clip["bones"]["body_root"]["translate"]))
            if family == "card_shiv":
                self.assertEqual(clip["slots"]["vfx_blade_01"], source["slots"]["vfx_blade_01"])
                self.assertFalse(any(r["name"] for r in clip["slots"]["vfx_moon_easter"]["attachment"]))
        self.assertEqual(len(poses), 7)

    def test_backflip(self):
        self.assertEqual(self.routes["backflip"]["anim"], "card_backflip_star")
        self.assertFalse(self.routes["backflip"]["enemy_hit_allowed"])
        self.assertEqual(self.routes["backflip"]["target_mode"], "none")
        self.assertEqual({k for k, v in self.routes.items() if v["anim"] == "card_backflip"},
                         {"anticipate", "escape_plan", "sidestep"})
        self.assertEqual(self.routes["expertise"]["anim"], "card_wear_well_laid_plans")
        self.assertEqual(self.routes["speedster"]["anim"], "card_footwork")
        atlas = text(ART / "skeleton/hakimi.atlas").splitlines()
        for key in ("hakimi_turn.png", "flip_glance", "flip_watch", "flip_profile", "flip_cheer"):
            self.assertIn(key, atlas)
        page = (ART / "skeleton/hakimi_turn.png").read_bytes()
        self.assertEqual(struct.unpack(">II", page[16:24]), (1254, 1254))
        tracks = self.rig["animations"]["card_backflip_star"]["slots"]
        for slot in ("flip_skull", "hand_l_swap", "hand_r_swap", "vfx_shield_wall",
                     "vfx_card_01", "vfx_card_02", "vfx_star_burst"):
            keys = tracks[slot]["attachment"]
            self.assertIsNone(keys[0]["name"], slot)
            self.assertIsNone(keys[-1]["name"], slot)
            self.assertTrue(all(a["time"] < b["time"] for a, b in pairwise(keys)), slot)
        for side in ("l", "r"):
            slot = f"hand_{side}_swap"
            mesh = self.rig["skins"][0]["attachments"][slot]["flip_" + slot]
            vertices = iter(mesh["vertices"])
            weighted = set()
            count = len(mesh["uvs"]) // 2
            for _ in range(count):
                total = 0
                for _ in range(next(vertices)):
                    weighted.add(self.rig["bones"][next(vertices)]["name"])
                    next(vertices)
                    next(vertices)
                    weight = next(vertices)
                    self.assertGreater(weight, 0)
                    total += weight
                self.assertAlmostEqual(total, 1, delta=1e-5)
            self.assertIsNone(next(vertices, None))
            self.assertLess(max(mesh["triangles"]), count)
            self.assertEqual(weighted, {"hand_" + side, *(f"flip_{side}_{k}" for k in ("thumb", "index", "outer"))})

    def test_status_ids(self):
        # Bullet Time is a display variant of No Draw. It is not another game power.
        ordinary = constant(self.auras, "IDS")
        charms = constant(self.sky, "CHARMS")
        self.assertEqual(len(set(ordinary) | set(charms)), 63)
        parts = constant(self.sky, "PARTS")
        self.assertEqual(set(parts), set(ordinary.values()) | {"bullet_time"})
        self.assertEqual(ordinary["no_draw"], "no_draw")
        groups = [k for family in constant(self.sky, "FAMILIES") for k in family]
        self.assertCountEqual(groups, parts + charms)
        self.assertEqual(len(set(groups)), 64)

    def test_power_openings(self):
        plays = text(PATCHES / "PowerOpeningPatch.cs")
        cards = plays.split("HashSet<string> Cards", 1)[1].split("};", 1)[0]
        sent = [k.lower() for k in re.findall(r'"([A-Z_]+)"', cards)]
        openings = constant(self.sky, "OPENINGS")
        self.assertEqual(len(sent), 31)
        self.assertCountEqual(sent, openings.keys())
        self.assertLessEqual(set(openings.values()), set(constant(self.sky, "PARTS") + constant(self.sky, "CHARMS")))

    def test_preload_paths(self):
        for gd in (ART / "scripts").glob("*.gd"):
            for path in re.findall(r'preload\("res://gemini_silent/([^"]+)"\)', text(gd)):
                self.assertTrue((ART / path).is_file(), f"{gd.name}: {path}")
        for script in ("hakimi_tide.gd", "hakimi_poison_impact.gd"):
            self.assertTrue((ART / "scripts" / script).is_file(), script)
        for patch, script, method in (("TideImpact", "hakimi_tide", "setup_tide"),
                                      ("PoisonImpactPatch", "hakimi_poison_impact", "setup_poison_impact")):
            cs = text(PATCHES / (patch + ".cs"))
            self.assertIn("res://gemini_silent/scripts/" + script + ".gd", cs)
            self.assertIn('"' + method + '"', cs)
            self.assertIn("func " + method + "(", text(ART / "scripts" / (script + ".gd")))

    def test_constellation_opening_delegation(self):
        # Follow the production preload, its instance, and a call from the actual
        # canvas callback. A comment, an unused helper, or an empty wrapper fails.
        facade = self.sky
        opening = text(ART / "scripts/hakimi_constellation_opening.gd")
        binding = re.search(r"^const\s+(\w+)\s*:?=\s*preload\("
                            r'["\']res://gemini_silent/scripts/hakimi_constellation_opening\.gd["\']'
                            r"\)", facade, re.M)
        self.assertIsNotNone(binding)
        instance = re.search(r"^\s*(?:var\s+)?(\w+)(?:\s*:\s*\w+)?\s*:?=\s*"
                             + re.escape(binding[1]) + r"\.new\(", facade, re.M)
        self.assertIsNotNone(instance)
        # A canvas callback can borrow/return the canvas around a separate local
        # render function; only a path reachable from _draw is a real delegate.
        local = set(re.findall(r"(?m)^func\s+(\w+)\(", facade))
        reached, pending = {}, ["_draw"]
        while pending:
            fn = pending.pop()
            if fn not in reached:
                reached[fn] = gd_function(facade, fn)
                pending.extend(local.intersection(re.findall(r"(?<![\w.])(\w+)\(", reached[fn])))
        self.assertRegex("\n".join(reached.values()), r"(?m)^\s*"
                         + re.escape(instance[1]) + r"\._passage\(\)")
        self.assertNotRegex(facade, r"(?m)^(?:static )?func _(?:sky_cloud|sky_grains|passage)\(")
        self.assertIn("_sky_reach()", gd_function(opening, "_passage"))

    def test_constellation_module_graph(self):
        # Check the direction of every local script edge, including UID loads
        # and global class names. Top-level reachability rejects orphan helpers.
        scripts = ART / "scripts"
        allowed = {"facade": {"opening", "wardrobe", "gesture", "paint", "state"},
                   "opening": {"wardrobe", "paint", "state"}, "wardrobe": {"paint", "state"},
                   "gesture": {"state"}, "paint": {"state"}, "state": set()}
        paths = {k: scripts / ("hakimi_constellation" + ("" if k == "facade" else "_" + k) + ".gd")
                 for k in allowed}
        self.assertEqual(set(scripts.glob("hakimi_constellation*.gd")), set(paths.values()))
        self.assertEqual(text(paths["facade"].with_suffix(".gd.uid")).strip(), "uid://bydel40rtbtvg")
        sources = {k: text(p) for k, p in paths.items()}
        uid = {k: text(p.with_suffix(".gd.uid")).strip() for k, p in paths.items()}
        self.assertEqual(len(set(uid.values())), len(paths))
        graph = {}
        for k, source in sources.items():
            # Leave quoted paths intact, but ignore commented-out edges.
            code = re.sub(r'("(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|#[^\n]*)',
                          lambda m: "" if m[0].startswith("#") else m[0], source)
            graph[k] = set()
            for target, path in paths.items():
                if re.search(r'["\'](?:[^"\'\n]*/)?' + re.escape(path.name) + r'["\']', code
                             ) or uid[target] in code:
                    graph[k].add(target)
                name = re.search(r"(?m)^class_name\s+(\w+)", sources[target])
                if name and target != k and re.search(r"\b" + name[1] + r"\b", code):
                    graph[k].add(target)
            self.assertLessEqual(graph[k], allowed[k], f"{k}: unexpected {graph[k] - allowed[k]}")
        reachable, pending = set(), ["facade"]
        while pending:
            module = pending.pop()
            if module not in reachable:
                reachable.add(module)
                pending.extend(graph[module])
        self.assertEqual(reachable, set(allowed))
        self.assertRegex(sources["facade"], r"(?m)^extends Node2D\b")
        for k in allowed.keys() - {"facade"}:
            self.assertNotRegex(sources[k], r"(?m)^extends\s+(?:Node\w*|CanvasItem)\b")
        facade = sources["facade"]
        for method in ("attach_rig", "observe", "advance", "on_benefit", "cast_card", "reset_opening",
                       "set_party_layout", "reserve_cast_space", "light_costume", "current_lead",
                       "cancel_emphasis", "scabbard_at", "allow_ward_echo", "ward_at_rest",
                       "neutral_card_cast", "_forget_gesture"):
            self.assertRegex(facade, r"(?m)^func\s+" + method + r"\(")
        for field in ("_cast", "_rear", "_remaining", "_clearance"):
            self.assertRegex(facade, r"(?m)^var\s+" + field + r"\b")
        helper_bindings = re.findall(r"(?m)^const\s+(\w+)\s*:?=\s*preload\("
                                     r'["\'][^"\']*/hakimi_constellation_\w+\.gd["\']\)', facade)
        for callback in ("advance", "_draw", "_dress"):
            body = gd_function(facade, callback)
            self.assertNotRegex(body, r"\b(?:load|preload|ResourceLoader\.load)\s*\(")
            for binding in helper_bindings:
                self.assertNotRegex(body, r"\b" + re.escape(binding) + r"\.new\s*\(")
        for name in ("PARTS", "CHARMS", "FAMILIES", "OPENINGS"):
            self.assertTrue(constant(sources["facade"], name))
            for k in allowed.keys() - {"facade"}:
                self.assertNotRegex(sources[k], r"(?m)^const\s+" + name + r"\s*:?\s*=")

    def test_temporary_power_aliases(self):
        # Source/data contract (the adjacent Godot probe calls the actual methods).
        aliases = constant(self.auras, "ALIASES")
        normalizer = gd_function(self.auras, "normalize_power_key_to_aura_id")
        for key, target in (("TemporaryDexterityPower", "footwork"),
                            ("TemporaryThornsPower", "abrasive")):
            compact = key.lower().removesuffix("power")
            self.assertEqual(aliases[compact], target)
            self.assertNotIn(compact, constant(self.auras, "IDS"))
        self.assertIn("ALIASES.get(", normalizer)
        self.assertIn('trim_prefix("visible.")', normalizer)
        self.assertIn('trim_prefix("power.")', normalizer)
        self.assertIn('replace("_","")', normalizer.replace(" ", ""))

    def test_retired_assets_are_absent_and_unreferenced(self):
        stems = []
        uids = []
        for folder, ext, words, uid_a, uid_b in RETIRED_ART:
            stem = "_".join(words)
            path = ART / folder / (stem + "." + ext)
            self.assertFalse(path.exists(), path)
            self.assertFalse(Path(str(path) + (".import" if ext == "png" else ".uid")).exists(), path)
            stems.append(stem.encode("ascii"))
            uids.append(("uid://" + uid_a + uid_b).encode("ascii"))
        pattern = re.compile(rb"(?<![A-Za-z0-9_])(?:" + b"|".join(stems)
                             + rb")(?![A-Za-z0-9_])|" + b"|".join(uids), re.I)
        # Stable stems catch extension/path assembly, UIDs catch indirect loads.
        # The second pass also joins adjacent string literals in source code.
        generated = {".godot", ".git", "bin", "obj", "__pycache__", "node_modules"}
        binary = {".png", ".wav", ".dll", ".exe", ".pdb", ".ctex", ".pck", ".zip",
                  ".pyc", ".webp", ".mp4", ".jpg", ".jpeg", ".ico", ".so", ".dylib"}
        for folder in ("godot", "src", "tests", "tools"):
            for parent, dirs, files in os.walk(ROOT / folder):
                dirs[:] = [d for d in dirs if d not in generated]
                for filename in files:
                    path = Path(parent) / filename
                    if path.suffix.lower() in binary:
                        continue
                    data = path.read_bytes()
                    if data.startswith((b"\xff\xfe", b"\xfe\xff")):
                        data = data.decode("utf-16").encode("utf-8")
                    match = pattern.search(data)
                    if not match and path.suffix.lower() in {".gd", ".cs", ".py", ".ps1"}:
                        joined = re.sub(rb"""(["'])\s*\+\s*["']""", b"", data)
                        match = pattern.search(joined)
                    if match:
                        self.fail(f"Retired asset reference {match[0]!r} in {path.relative_to(ROOT)}")

    def test_s2_new_art_import_contract(self):
        # The art director signed off these exact RGBA8 sources. Hashes protect
        # pixels as well as dimensions; sidecars must retain lossless import.
        assets = (
            ("hakimi_wraith_lunar_dial.png", (1024, 1024),
             "8025F6B737FC21F41CDC1089F3BAA21C51E88BAC3AE111EF4D987A9E3404655D"),
            ("hakimi_status_motifs_a.png", (1254, 1254),
             "F7E5F43B5893139E60803060C4745BCB5D06262A9A64F870ED7B98DF0ED86BE2"),
            ("hakimi_status_motifs_b.png", (1254, 1254),
             "8FA185CD7680B0F29B459B7184EB72B5E6C5DD900172FE67BB1BC4D0F762B340"),
        )
        folder = ART / "vfx_hd"
        reference = text(folder / "hakimi_four_motifs.png.import")
        uids = {re.search(r'(?m)^uid="(uid://[^"]+)"$', reference)[1]}
        for filename, size, digest in assets:
            with self.subTest(filename=filename):
                data = (folder / filename).read_bytes()
                self.assertEqual(data[:8], b"\x89PNG\r\n\x1a\n")
                self.assertEqual(data[12:16], b"IHDR")
                self.assertEqual(struct.unpack(">IIBB", data[16:26]), (*size, 8, 6))
                self.assertEqual(hashlib.sha256(data).hexdigest().upper(), digest)
                imported = text(folder / (filename + ".import"))
                self.assertIn('importer="texture"', imported)
                self.assertIn('type="CompressedTexture2D"', imported)
                self.assertIn(f'source_file="res://gemini_silent/vfx_hd/{filename}"', imported)
                self.assertRegex(imported, r'(?m)^path="res://\.godot/imported/'
                                 + re.escape(filename) + r'-[a-f0-9]+\.ctex"$')
                for param in ("compress/mode=0", "mipmaps/generate=true",
                              "process/fix_alpha_border=true", "process/premult_alpha=false"):
                    self.assertIn(param, reference.splitlines())
                    self.assertIn(param, imported.splitlines())
                uid = re.search(r'(?m)^uid="(uid://[^"]+)"$', imported)
                self.assertIsNotNone(uid)
                self.assertNotIn(uid[1], uids)
                uids.add(uid[1])

    def test_s2_art_region_contract(self):
        # Test positive binding to the signed-off crop, not sampled appearance.
        # The independent fixed-phase GPU render measures geometry and occlusion.
        wardrobe = text(ART / "scripts/hakimi_constellation_wardrobe.gd")
        code = "\n".join(line.partition("#")[0] for line in wardrobe.splitlines())
        for binding, filename in (("LUNAR_DIAL", "hakimi_wraith_lunar_dial.png"),
                                  ("STATUS_A", "hakimi_status_motifs_a.png"),
                                  ("STATUS_B", "hakimi_status_motifs_b.png")):
            self.assertRegex(code, r'(?m)^const\s+' + binding
                             + r'\s*:?=\s*preload\("res://gemini_silent/vfx_hd/'
                             + re.escape(filename) + r'"\)')
        regions = (
            ("LUNAR_DIAL", "LUNAR_REGION", (70, 71, 884, 883)),
            ("STATUS_A", "PLANNER_REGION", (71, 69, 496, 478)),
            ("STATUS_A", "INFINITE_REGION", (787, 649, 407, 575)),
            ("STATUS_B", "SPEEDSTER_REGION", (663, 44, 547, 546)),
            ("STATUS_B", "BURST_REGION", (39, 721, 547, 441)),
            ("STATUS_B", "DOUBLE_REGION", (678, 668, 517, 512)),
        )
        for texture, region, expected in regions:
            with self.subTest(region=region):
                found = re.search(r"(?m)^const\s+" + region
                                  + r"\s*:?=\s*Rect2\(\s*([^()]+)\)", code)
                self.assertIsNotNone(found)
                self.assertEqual(tuple(float(n) for n in found[1].split(",")), expected)
                # A spare declaration is not enough; pair the appropriate texture
                # and region in the actual draw call or the region-drawing helper.
                use = (r"\b_motif\(\s*[^,\n]+,\s*" + texture
                       + r"\s*,\s*" + region + r"\b"
                       + r"|\bdraw_texture_rect_region\(\s*" + texture
                       + r"\s*,[^\n]*\b" + region + r"\b")
                self.assertRegex(code, use)

    def test_r2_signed_hd_imports(self):
        folder = ART / "vfx_hd"
        reference = text(folder / "hakimi_four_motifs.png.import")
        # Normalize whitespace/order, but keep every importer setting and value.
        def params(imported):
            return sorted(line.strip() for line in imported.split("[params]", 1)[1].splitlines()
                          if line.strip() and not line.lstrip().startswith(";"))

        wanted = params(reference)
        for setting in ("compress/mode=0", "mipmaps/generate=true",
                        "process/fix_alpha_border=true", "process/premult_alpha=false"):
            self.assertIn(setting, wanted)
        uid_owners = {}
        for sidecar in folder.glob("*.png.import"):
            uid = re.search(r'(?m)^uid="(uid://[^"]+)"$', text(sidecar))
            if uid:
                uid_owners.setdefault(uid[1], []).append(sidecar.name)
        for filename, size, digest, *_ in R2_HD_ART:
            with self.subTest(filename=filename):
                raw = (folder / filename).read_bytes()
                self.assertEqual(raw[:8], b"\x89PNG\r\n\x1a\n")
                self.assertEqual(raw[12:16], b"IHDR")
                self.assertEqual(struct.unpack(">IIBB", raw[16:26]), (*size, 8, 6))
                self.assertEqual(hashlib.sha256(raw).hexdigest().upper(), digest)
                imported = text(folder / (filename + ".import"))
                self.assertIn('importer="texture"', imported.splitlines())
                self.assertIn('type="CompressedTexture2D"', imported.splitlines())
                self.assertIn(f'source_file="res://gemini_silent/vfx_hd/{filename}"', imported.splitlines())
                cache = re.search(r'(?m)^path="(res://\.godot/imported/' + re.escape(filename)
                                  + r'-[a-f0-9]+\.ctex)"$', imported)
                self.assertIsNotNone(cache)
                self.assertIn(f'dest_files=["{cache[1]}"]', imported.splitlines())
                uid = re.search(r'(?m)^uid="(uid://[^"]+)"$', imported)
                self.assertIsNotNone(uid)
                self.assertEqual(uid_owners[uid[1]], [filename + ".import"])
                self.assertEqual(params(imported), wanted)

    def test_r2_active_hd_crops(self):
        wardrobe = text(ART / "scripts/hakimi_constellation_wardrobe.gd")
        code = "\n".join(line.partition("#")[0] for line in wardrobe.splitlines())
        dispatch = gd_function(code, "_status_rework")
        motif_draw = gd_function(code, "_motif")
        self.assertRegex(motif_draw, r"\bdraw_texture_rect_region\(\s*tex\s*,[^\n]*,\s*region\s*,")
        for filename, _, _, power, handler, texture, region, crop in R2_HD_ART:
            with self.subTest(power=power):
                self.assertRegex(code, r"(?m)^const\s+" + texture + r'\s*:?=\s*preload\("'
                                 + re.escape("res://gemini_silent/vfx_hd/" + filename) + r'"\)')
                found = re.search(r"(?m)^const\s+" + region + r"\s*:?=\s*Rect2\(([^()]+)\)", code)
                self.assertIsNotNone(found)
                self.assertEqual(tuple(float(n) for n in found[1].split(",")), crop)
                self.assertRegex(dispatch, r"\b" + handler + r"\(\s*[^,]+,\s*_rw_power\(\s*"
                                 + re.escape('"' + power + '"') + r"\s*\)")
                # A spare preload, a standalone demo, or a draw under another
                # status cannot substitute for the approved live power handler.
                body = gd_function(code, handler)
                self.assertRegex(body, r"\b_motif\(\s*[^,\n]+,\s*" + texture
                                 + r"\s*,\s*" + region + r"\s*,")
                if power in {"abrasive", "sneaky"}:
                    self.assertNotRegex(body, r"\b(?:SNEAKY_EYES_REGION|SNEAKY_TAIL_REGION|THORN_REGION)\b")

    def test_s2_phase_uniform_contract(self):
        # Neutral defaults are required for the existing effects. Runtime A/B
        # covers the actual three-way shader compositing and tier-zero behavior.
        shader = text(ART / "shaders/hakimi_rim_light.gdshader")
        shader = re.sub(r"/\*.*?\*/|//[^\n]*", "", shader, flags=re.S)
        light = gd_function(self.sky, "light_costume")
        uniform_names = ("wraith_phase", "intangible_phase", "shadowmeld_phase", "phase_clock")
        for name in uniform_names:
            with self.subTest(uniform=name):
                hint = (r"\s*:\s*hint_range\(\s*0(?:\.0*)?\s*,\s*1(?:\.0*)?\s*\)"
                        if name != "phase_clock" else "")
                declaration = r"\buniform\s+float\s+" + name + hint + r"\s*=\s*0(?:\.0*)?\s*;"
                self.assertRegex(shader, declaration)
                self.assertRegex(re.sub(declaration, "", shader), r"\b" + name + r"\b")
                self.assertRegex(light, r'\.set_shader_parameter\(\s*"' + name + r'"\s*,')
        self.assertRegex(light, r'\.set_shader_parameter\(\s*"phase_clock"\s*,\s*(?:_frame\.)?_clock\b')
        self.assertNotRegex(shader, r"\bTIME\b")
        self.assertRegex(shader, r"\bv_slot_color\s*=\s*COLOR\s*;")
        fragment = shader.split("void fragment()", 1)[1]
        self.assertRegex(fragment, r"\bv_slot_color\b")
        self.assertNotRegex(fragment, r"\*\s*COLOR\b|\bCOLOR\s*\*")

    def test_trail_factory_isolation(self):
        trail = text(PATCHES / "CardTrailPatch.cs")
        self.assertIn("nameof(NCardTrailVfx._Ready)", trail)
        self.assertNotIn("nameof(NCardTrailVfx.Create)", trail)
        self.assertIn("typeof(Patches.CardTrailPatch)", text(PATCHES.parent / "ModEntry.cs"))

    def test_multiplayer_teammate_replacement(self):
        cfg = text(PATCHES.parent / "GeminiSilentConfig.cs")
        self.assertIn("public static bool ReplaceTeammateSilent { get; set; } = true;", cfg)
        self.assertRegex(cfg, r"\[ConfigIgnore\]\s*public static bool LocalPlayerOnly")
        cv = text(PATCHES / "CreatureVisualsPatch.cs")
        self.assertNotIn("EnableSkeleton && !isRemote", cv)
        self.assertIn("!isRemote && GeminiSilentConfig.EnableFullScreenFinisherEffects", cv)
        scene = text(PATCHES / "SceneCharacterPatch.cs")
        self.assertIn("nameof(NRestSiteCharacter.FlipX)", scene)
        self.assertIn("FlipRestSiteHakimi", scene)
        cutin = text(PATCHES / "CutInPatch.cs")
        self.assertNotIn("IsEligibleLocalSilent", cutin)
        loc = text(PATCHES / "LocalizationPatch.cs")
        self.assertIn("GEMINISILENT-REPLACE_TEAMMATE_SILENT.title", loc)
        self.assertIn("GEMINISILENT-REPLACE_TEAMMATE_SILENT.hover.desc", loc)

    def test_death_visual_reparent_safety(self):
        dv_gd = text(ROOT / "godot/GeminiSilentIcons/gemini_silent_icons/scripts/hakimi_death_visual.gd")
        self.assertIn("if not is_queued_for_deletion():", dv_gd)
        self.assertIn("func _enter_tree()", dv_gd)
        self.assertIn("func is_healthy() -> bool:", dv_gd)
        self.assertIn("Node.PROCESS_MODE_ALWAYS", dv_gd)
        dv_cs = text(PATCHES / "DeathVisualPatch.cs")
        self.assertIn("MoveCreaturesPrefix", dv_cs)
        self.assertIn("CollectPreReparentCombatSilentVisuals", dv_cs)
        self.assertIn("IsHealthyDeathVisual", dv_cs)
        self.assertIn("clear_active_powers", dv_cs)
        self.assertIn("ReadyAlreadyDeadPostfix", dv_cs)


if __name__ == "__main__":
    unittest.main()
