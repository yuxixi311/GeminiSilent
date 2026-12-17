"""Append four event-free hit reactions to the shipped 55-track rig without rebuilding art.

Use --check for a read-only consistency test. The default writes a verified replacement
of the generated suffix only. Body positions use Spine's y-up coordinates.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import sys
from pathlib import Path

from hakimi_animations import AnimBuilder, MICRO_SLOTS, _add_wind_secondary

TARGET = (Path(__file__).resolve().parents[2] /
          "godot/GeminiSilent/gemini_silent/skeleton/hakimi.spine-json")
DURATIONS = {"react_guard": .72, "react_hit": .48, "react_heavy": .90, "react_critical": 1.20}
HURT = "expr_05_hurt_wince"
RESOLVE = "expr_06_low_hp_defiant"
REST = "mouth_01_smirk_fang"
GRIN = "mouth_02_grin_fierce"


def pose(a, t, center, torso, near, far, ease="smooth"):
    """Support on the heels, then transmit the impulse from pelvis to wrists."""
    a.trans("body_root", t, *center, ease)
    for bone, angle in zip(("hip", "spine_lower", "chest", "neck", "head"), torso, strict=True):
        a.rot(bone, t, angle, ease)
    for side, chain in (("r", near), ("l", far)):
        for name, angle in zip((f"arm_{side}_upper", f"arm_{side}_forearm", f"hand_{side}"),
                               chain, strict=True):
            a.rot(name, t, angle, ease)


def response(a, ears, wind, hair, orbs):
    """Secondary motion lags behind the body. Leave the ground and both IK goals fixed."""
    for t, right, left in ears:
        a.rot("ear_cat_r", t, right)
        a.rot("ear_cat_l", t, left)
    _add_wind_secondary(a, wind, scale_mag=.48, lag=.027)
    for t, angle in hair:
        a.rot("hair_back_root", t, angle * .67)
    for t, lx, ly, rx, ry in orbs:
        a.trans("star_orb_left", t, lx, ly)
        a.trans("star_orb_right", t, rx, ry)


def guard(a):
    # Palm catches the blow. The ears rebound before her grin, followed by a quick wink.
    a.face_micro(0, brow_r_rot=-9, brow_l_rot=8)
    a.set_hand_l(.035, "open_palm", False)
    a.set_hand_l(.37)
    pose(a, .055, (-15, -47), (1, 2, 4, -3, -7), (20, 16, 4), (31, 13, -7))
    pose(a, .135, (-27, -77), (2, 3, 4, -5, -11), (25, 19, 6), (38, 14, -8))
    pose(a, .205, (-23, -74), (1, 2, 3, -4, -9), (24, 19, 5), (37, 13, -7))
    pose(a, .35, (3, -9), (1, 3, 5, 2, 7), (-9, -3, 1), (42, 12, -7))
    pose(a, .46, (12, -30), (-2, -3, -3, 2, 8), (-14, -5, 2), (13, -2, -3))
    pose(a, .57, (7, -17), (-1, -1, -2, 2, 5), (-7, 1, 0), (3, -4, 1))
    a.face_micro(.22, mouth=GRIN, brow_r_xy=(0, 2), brow_l_xy=(0, 2))
    a.face_micro(.285, r_open=False, mouth=GRIN, brow_r_xy=(0, 2), brow_l_xy=(0, 2))
    a.face_micro(.51, mouth=GRIN)
    a.face_micro(.64, mouth=REST)
    response(a, [(.095, 19, -17), (.185, 18, -19), (.295, -16, 15), (.39, 4, -3),
                 (.47, -12, 9), (.56, -3, 1)],
             [(.11, 7), (.23, -4), (.37, -10), (.51, 6), (.58, -2)],
             [(.12, 6), (.32, -10), (.48, 5)],
             [(.14, 54, -48, -57, -84), (.345, 6, 38, -17, 29), (.51, -16, -7, 25, 7)])


def hit(a):
    # A quick asymmetric flinch, pulling one shoulder in, followed by a smaller check.
    a.face_native(0, HURT)
    a.face_micro(.225, mouth=REST, sy_r=.76, sy_l=.9, brow_r_rot=-8, brow_l_rot=7)
    a.face_micro(.36, mouth=REST)
    pose(a, .045, (-15, -37), (1, 2, 5, -3, -12), (10, 9, 3), (-12, -6, -3))
    pose(a, .105, (-37, -60), (2, 6, 8, -7, -19), (19, 18, 5), (-26, -12, -6))
    pose(a, .165, (-30, -65), (1, 3, 3, -7, -17), (20, 19, 4), (-20, -9, -5))
    pose(a, .275, (1, -32), (-2, -4, -5, 1, 6), (8, 10, -2), (10, 5, 2))
    pose(a, .36, (2, -17), (0, 1, 1, 0, 3), (-5, 1, 0), (1, -3, 0))
    response(a, [(.055, 23, -15), (.12, 24, -23), (.235, 15, -7), (.32, -7, 4)],
             [(.105, -9), (.21, 7), (.345, -3)],
             [(.08, 6), (.155, 13), (.31, 3)],
             [(.135, -44, -26, -29, 43), (.295, 17, 24, 12, -15)])


def heavy(a):
    # Thrown back, then the knees absorb the impact. One failed rise before recovery.
    a.face_native(0, HURT)
    a.face_native(.48, RESOLVE)
    a.face_micro(.8, mouth=REST)
    pose(a, .06, (-15, -39), (2, 5, 7, 3, 6), (-12, 5, -4), (-15, -7, -5))
    pose(a, .145, (-34, -48), (4, 10, 14, 4, 11), (-23, -8, -7), (-36, -18, -7))
    pose(a, .20, (-37, -55), (4, 10, 13, 4, 10), (-23, -7, -6), (-37, -17, -5), "ease_in")
    pose(a, .355, (-30, -113), (-4, -10, -13, -3, -9), (21, 20, 2), (5, 7, -3))
    pose(a, .42, (-30, -114), (-4, -10, -13, -2, -7), (22, 20, 3), (8, 10, -1))
    pose(a, .545, (-22, -79), (-2, -6, -9, 2, 7), (15, 16, 4), (24, 10, 4))
    pose(a, .62, (-20, -88), (-3, -7, -10, 2, 5), (19, 14, 4), (19, 8, 5))
    pose(a, .805, (-1, -16), (0, 0, 1, 1, 3), (-6, 2, 0), (4, -1, 1))
    response(a, [(.06, 24, -24), (.36, 23, -23), (.44, 24, -20), (.58, 14, -14),
                 (.635, 19, -16), (.79, 0, 1)],
             [(.135, -12), (.24, 4), (.385, 12), (.55, -9), (.65, 6), (.76, -4)],
             [(.145, -19), (.225, -16), (.36, 21), (.425, 19), (.58, 9), (.73, 4)],
             [(.14, -59, 39, 58, -45), (.37, 24, -158, -54, -136),
              (.54, -12, -68, -18, -62), (.64, -9, -97, -24, -86), (.807, 5, 18, 18, 27)])


def critical(a):
    # Fold low. Two uneven breaths; ears and eyes recover before the legs can follow.
    a.face_native(0, HURT)
    a.face_native(.39, RESOLVE)
    a.face_micro(1.12, mouth=REST)
    pose(a, .065, (-16, -58), (-2, -5, -9, -3, -6), (15, 14, 3), (14, 13, 0))
    pose(a, .19, (-27, -122), (-5, -13, -16, -4, -6), (24, 20, 4), (14, 11, -3))
    pose(a, .25, (-29, -117), (-4, -12, -14, -3, -6), (21, 17, 3), (13, 9, -2))
    pose(a, .32, (-25, -123), (-5, -13, -16, -4, -5), (25, 20, 3), (16, 12, -2))
    pose(a, .49, (-20, -101), (-4, -11, -12, 6, 16), (19, 18, 6), (30, 16, -3))
    pose(a, .615, (-21, -117), (-4, -13, -15, 3, 12), (24, 20, 3), (21, 13, -2))
    pose(a, .68, (-19, -109), (-4, -12, -14, 5, 14), (20, 17, 4), (26, 15, -3))
    pose(a, .735, (-20, -115), (-4, -12, -15, 4, 12), (23, 19, 3), (21, 13, -2))
    pose(a, .875, (-10, -92), (-4, -9, -11, 7, 15), (16, 14, 5), (32, 16, -5))
    pose(a, .95, (-9, -96), (-4, -9, -12, 6, 15), (18, 16, 5), (30, 13, -4))
    pose(a, 1.12, (0, -27), (-1, -3, -5, 2, 6), (4, 8, 2), (10, 2, -1))
    for t, scale in [(.19, .965), (.32, .967), (.49, 1.044), (.615, .966), (.74, .981),
                     (.865, 1.039), (.95, 1.005)]:
        a.scale("chest", t, .994 + (scale - 1) * .36, scale)
    response(a, [(.09, 23, -24), (.35, 24, -23), (.465, 11, -20), (.54, 17, -14),
                 (.645, 22, -22), (.71, 18, -23), (.79, 22, -17), (.88, 8, -9),
                 (.97, 17, -12), (1.08, 7, -6)],
             [(.18, 12), (.275, -6), (.37, 5), (.5, -8), (.63, 5), (.76, 2), (.89, -6), (1.04, 4)],
             [(.175, 24), (.28, 19), (.35, 23), (.5, 9), (.62, 16), (.74, 14), (.855, 6), (1., 10)],
             [(.25, 45, -181, -50, -188), (.48, 31, -124, -22, -118),
              (.67, 34, -163, -32, -169), (.885, 31, -91, -15, -87), (1.01, 26, -94, -12, -91)])


def sample(keys, field, t):
    """Evaluate a generated Spine cubic, using its two absolute control points."""
    if t <= keys[0]["time"]:
        return keys[0][field]
    for k, n in zip(keys, keys[1:]):
        if t > n["time"]:
            continue
        ci = 4 if field == "y" else 0
        x1, y1, x2, y2 = k["curve"][ci:ci + 4]
        def bezier(a, b, c, d, u):
            v = 1. - u
            return a*v*v*v + 3.*b*v*v*u + 3.*c*v*u*u + d*u*u*u
        lo, hi = 0., 1.
        for _ in range(14):
            f = (lo + hi) * .5
            if bezier(k["time"], x1, x2, n["time"], f) < t:
                lo = f
            else:
                hi = f
        return bezier(k[field], y1, y2, n[field], f)
    return keys[-1][field]


def ankle_keys(skeleton, anim, side, duration):
    """Counter-rotate only the shoe collar's shin weights when the knee bends.

    The IK target and level sole never move. At deep flexion, a linear blend of
    the shin and the foot used to turn the outside corner of the cuff inside out.
    Limit the extra twist at the seam rather than relaxing either IK constraint.
    """
    rig = {b["name"]: b for b in skeleton["bones"]}
    root = rig["body_root"]
    thigh = rig[f"leg_{side}_thigh"]
    shin = rig[f"leg_{side}_shin"]
    foot = rig[f"ik_foot_{side}"]
    mesh = f"foot_{side}_shoe"
    skin = skeleton["skins"][0]["attachments"][mesh][mesh]
    data = iter(skin["vertices"])
    weights = []
    for count in data:
        for _ in range(count):
            bone, x, y, _weight = next(data), next(data), next(data), next(data)
            weights.append((x - shin["length"], y) if skeleton["bones"][bone] == shin else (0., 0.))
    a, b = thigh["length"], shin["length"]
    nominal = math.radians(thigh["rotation"] + shin["rotation"])
    pos = anim["bones"]["body_root"]["translate"]
    hip = anim["bones"]["hip"]["rotate"]
    frames = []
    times = {k["time"] for k in pos}
    times.update(round(i/36., 4) for i in range(1, math.ceil(duration*36)))
    for t in sorted(times):
        theta = math.radians(sample(hip, "value", t))
        ct, st = math.cos(theta), math.sin(theta)
        dx = foot["x"] - root["x"] - sample(pos, "x", t) - (ct*thigh["x"] - st*thigh["y"])
        dy = foot["y"] - root["y"] - sample(pos, "y", t) - (st*thigh["x"] + ct*thigh["y"])
        span = math.hypot(dx, dy)
        if span / (a+b) > .978:
            raise ValueError(f"IK_{side} exceeds 97.8% at {t}")
        delta = math.atan2(dy, dx) - math.acos((b*b + span*span - a*a)/(2*b*span)) - nominal
        limit = math.radians(5)
        correction = min(limit, max(-limit, delta)) - delta
        co, si = math.cos(correction)-1, math.sin(correction)
        offsets = [round(v, 3) for x, y in weights for v in (x*co - y*si, x*si + y*co)]
        while offsets and offsets[-1] == 0:
            offsets.pop()
        frames.append({"time": t, "vertices": offsets})
    return {mesh: {mesh: {"deform": frames}}}


def correct_cloth(skeleton, anim, duration):
    # Spread the large tail sweep over the base. The wide curved tip mesh can
    # tolerate less relative twist than a straight ribbon of the same length.
    for i in range(1, 6):
        keys = anim["bones"][f"tail_{i}"]["rotate"]
        scale = 2.6 if i == 1 else .30
        base = -5. if i == 1 else 0.
        for k in keys:
            k["value"] = round(base + k["value"] * scale, 3)
            if "curve" in k:
                for j in (1, 3):
                    k["curve"][j] = round(base + k["curve"][j] * scale, 3)
    anim["attachments"] = {"default": {
        **ankle_keys(skeleton, anim, "l", duration),
        **ankle_keys(skeleton, anim, "r", duration),
    }}




def build(skeleton):
    idle = skeleton["animations"]["idle_loop"]
    result = {}
    for name, author in zip(DURATIONS, (guard, hit, heavy, critical), strict=True):
        duration = DURATIONS[name]
        a = AnimBuilder(name, duration, loop=False)
        a.ground_shadow(True, .70)
        a.set_hand_r(0)
        a.set_hand_l(0)
        author(a)
        # Use the actual shipped idle pose, including the hair, tail and star phases.
        # Fade into the leading guard/hit naturally even if the engine omits crossfade.
        for t in (0., duration):
            for bone, timelines in idle["bones"].items():
                for kind, keys in timelines.items():
                    k = keys[0]
                    if kind == "rotate":
                        a.rot(bone, t, k["value"], "ease_out" if t == 0 else "smooth")
                    elif kind == "translate":
                        a.trans(bone, t, k["x"], k["y"], "ease_out" if t == 0 else "smooth")
                    elif kind == "scale":
                        a.scale(bone, t, k["x"], k["y"])
            a.rot("hair_back_root", t, 0.)
        anim = a.to_json()
        assert set(anim) == {"bones", "slots"}
        assert set(anim["bones"]) <= {b["name"] for b in skeleton["bones"]}
        attachments = skeleton["skins"][0]["attachments"]
        face = {}
        for slot, channels in anim["slots"].items():
            assert not slot.startswith("vfx_") or slot == "vfx_ground_shadow"
            for key in channels.get("attachment", []):
                assert not key["name"] or key["name"] in attachments[slot], (name, slot, key)
                if slot in MICRO_SLOTS or slot == "face_native_expr":
                    face.setdefault(key["time"], {})[slot] = key["name"]
        for frame in face.values():
            assert set(frame) == {*MICRO_SLOTS, "face_native_expr"}
            native = bool(frame["face_native_expr"])
            assert native != bool(frame["face_micro_base"])
            if native:
                assert all(not frame[slot] for slot in MICRO_SLOTS)
        correct_cloth(skeleton, anim, duration)
        result[name] = anim
    return result


def render(raw):
    base = json.loads(raw)
    assert base["skeleton"]["spine"] == "4.2.43"
    names = list(base["animations"])
    # Preserve all existing byte sequences. On a repeat run replace only our own suffix.
    if names[-4:] == list(DURATIONS):
        raw = raw[:raw.rindex(b',"react_guard":')] + b"}}"
        base = json.loads(raw)
    if len(base["animations"]) != 55 or set(base["animations"]) & DURATIONS.keys():
        raise ValueError("Expected the 55-animation release rig, optionally followed by these four reactions")
    if not raw.endswith(b"}}") or list(base)[-1] != "animations":
        raise ValueError("Unexpected JSON layout")
    data = build(base)
    out = raw[:-2] + b"," + json.dumps(data, separators=(",", ":")).encode()[1:] + b"}"
    assert json.loads(out) == {**base, "animations": {**base["animations"], **data}}
    return out


# The promoted 75-track rig includes hand-edited poses. Rebuilding the old
# 55-track suffix would discard those edits. Check these four clips individually
# without pinning unrelated animation data or JSON formatting.
PROMOTED_SHA256 = {
    "react_guard": "04379dc9e5fd412852c5b2b273fd942a89abcdc9d0d4796bd4e44fdd063f3a32",
    "react_hit": "247619a487ea23ab5b566d9b4101191dfe989c8dd5749fc52b8b3a7a091bd514",
    "react_heavy": "260d3ef76edb1deac8cdc0f5c3312e3e8de1dafb46ecbb0bb31981c5f55476d1",
    "react_critical": "c5655f3904f585946ffc7e75d6c6729b6cc28c28a8c30171f483fe8f5dd65044"
}


def check_promoted(model):
    if model["skeleton"]["spine"] != "4.2.43":
        raise ValueError("Unexpected Spine version")
    for name, expected in PROMOTED_SHA256.items():
        clip = model["animations"].get(name)
        if not clip or clip.get("events"):
            raise ValueError(f"Missing or event-bearing reaction {name}")
        encoded = json.dumps(clip, sort_keys=True, separators=(",", ":")).encode()
        if hashlib.sha256(encoded).hexdigest() != expected:
            raise ValueError(f"Review changed reaction {name} before updating the accepted fingerprint")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="check regeneration without writing")
    parser.add_argument("--rig", type=Path, default=TARGET)
    args = parser.parse_args()
    raw = args.rig.read_bytes()
    model = json.loads(raw)
    if len(model["animations"]) in (75, 80):
        if not args.check:
            sys.exit("Promoted rig is read-only here. Use --check to verify the approved reactions.")
        check_promoted(model)
        print("Verified the four promoted reaction clips in the promoted rig")
        sys.exit(0)
    generated = render(raw)
    if args.check and generated != raw:
        sys.exit("Stale or missing reactions")
    if generated != raw:
        args.rig.write_bytes(generated)
    print("Verified 55 preserved animations +", DURATIONS)
