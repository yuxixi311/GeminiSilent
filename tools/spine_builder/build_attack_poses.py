"""Build nineteen action tracks in the approved 4.2.43 rig. Pass its path and optional --check."""

import json
import math
import sys
from copy import deepcopy
from itertools import pairwise
from pathlib import Path

import attack_expression
import attack_family
import attack_fit
import attack_flip
import attack_motion
import attack_sky
import attack_throw
import attack_venom
import attack_views

source = Path(sys.argv[1])
rig = json.loads(source.read_text("utf-8-sig"))
bones = {q["name"]: q for q in rig["bones"]}


# Pose beats are local Spine coordinates. Entry and release match the approved
# wear rig. Use non-overshooting Hermite tangents, separate eye/ear anticipation,
# and a delayed falloff along the hair and coat chains.
def channel(times, values, typ):
    names = ("value",) if typ == "rotate" else ("x", "y")
    vals = [(v,) if typ == "rotate" else v for v in values]
    assert len(times) == len(vals) and all(b > a for a, b in pairwise(times))
    lines = [
        dict(time=round(t, 5), **{n: round(v, 4) for n, v in zip(names, vs)}) for t, vs in zip(times, vals)
    ]
    for col in range(len(names)):
        q = [vs[col] for vs in vals]
        d = [(b - a) / (v - u) for a, b, u, v in zip(q, q[1:], times, times[1:])]
        slopes = [0] + [0 if a * b <= 0 else (2 * a * b) / (a + b) for a, b in pairwise(d)] + [0]
        for i, fr in enumerate(lines[:-1]):
            dt = (times[i + 1] - times[i]) / 3
            fr.setdefault("curve", []).extend(
                round(v, 6)
                for v in (
                    times[i] + dt,
                    q[i] + dt * slopes[i],
                    times[i + 1] - dt,
                    q[i + 1] - dt * slopes[i + 1],
                )
            )
    return lines


template = rig["animations"]["card_wear_tracking"]
new = {}


def build(length, beats, entries, wind):
    b = {}
    s = {}
    for bone, tracks in template["bones"].items():
        b[bone] = {}
        for typ, t in tracks.items():
            x = t[0]
            v = x["value"] if typ == "rotate" else (x["x"], x["y"])
            b[bone][typ] = channel([0, length], [v, v], typ)

    def write(name, vals, typ="rotate", ts=beats, delay=0):
        n = b[name]
        start = n[typ][0]
        v = start["value"] if typ == "rotate" else (start["x"], start["y"])
        n[typ] = channel([0] + [x + delay for x in ts] + [length], [v, *vals, v], typ)

    for row, values in entries.items():
        key, *dt = row.split("/")
        write(key, values, delay=float(dt[0] if dt else 0))
    for chain, weight in [
        ("hair_bangs_front", -0.42),
        ("hair_bun_r", -0.48),
        ("hair_side_lock_near_1", -0.68),
        ("hair_side_lock_near_2", -0.74),
        ("hair_side_lock_far_1", -0.54),
        ("hair_side_lock_far_2", -0.63),
        ("ahoge", -1.48),
        ("hairpin_star_l", 0.78),
        ("earring_star_l", -1.65),
        ("ribbon_l_1", 0.8),
        ("ribbon_l_2", 1.02),
        ("ribbon_l_3", 1.23),
        ("ribbon_r_1", 0.68),
        ("ribbon_r_2", 0.9),
        ("ribbon_r_3", 1.1),
        ("coat_l_1", 0.3),
        ("coat_l_2", 0.44),
        ("coat_l_3", 0.54),
        ("coat_r_1", 0.52),
        ("coat_r_2", 0.63),
        ("coat_r_3", 0.8),
        ("skirt_ruffles", 0.27),
        ("skirt_apron", 0.28),
        ("potion_flask_hip", 0.69),
    ]:
        lag = 0.027 + (0.026 * int(chain[-1]) if chain[-1].isdigit() else 0.032)
        write(
            chain,
            [b[chain]["rotate"][0]["value"] + weight * v for v in wind],
            delay=min(lag, (length - beats[-1]) * 0.82),
        )
    for k, t in template["slots"].items():
        s[k] = {key: [deepcopy(tl[0])] for key, tl in t.items()}

    return {"bones": b, "slots": s}


# Deliberately no particle, hit-count, or damage callbacks in the pose clips.
# Choreography in chest space. The two arm chains are independent of the
# ground-relative trunk animation baked by attack_motion.
# Time, far shoulder/elbow/wrist/knife, near shoulder/elbow/wrist/knife,
# counter-rotation of the tail, cloth and hair impulse.
def action(key, L, rows):
    times = [r[0] for r in rows]
    assert all(len(r) == 11 for r in rows)
    entries = {}
    keys = (
        "arm_l_upper",
        "arm_l_forearm",
        "hand_l/.005",
        "dagger_l/.005",
        "arm_r_upper",
        "arm_r_forearm",
        "hand_r/.005",
        "dagger_r/.005",
    )
    for i, label in enumerate(keys, 1):
        entries[label] = [q[i] for q in rows]
    clip = build(L, times, entries, [q[-1] for q in rows])
    new["card_" + key] = clip
    assert not set(clip["bones"]) - bones.keys()
    assert not clip.get("events")
    # Only the motion pass should move foot targets.
    for side in "lr":
        for timeline in clip["bones"]["ik_foot_" + side].values():
            for row in timeline:
                assert not any(row.get(q, 0) for q in ("value", "x", "y"))
    assert max(t["time"] for b in clip["bones"].values() for tr in b.values() for t in tr) == L


# channel() places the time controls at exactly 1/3 and 2/3 of each segment.
# The value Bezier can therefore use normalized time directly.
def signal(x, tl, typ):
    keys = ("value",) if typ == "rotate" else ("x", "y")
    for i, row in enumerate(tl):
        if i == len(tl) - 1 or tl[i + 1]["time"] > x:
            break
    nxt = tl[i + 1] if i + 1 < len(tl) else row
    if x <= row["time"] or row is nxt:
        return tuple(row[k] for k in keys)
    u = (x - row["time"]) / (nxt["time"] - row["time"])
    v = 1 - u
    return tuple(
        v**3 * row[k]
        + 3 * u * v * v * row["curve"][4 * i + 1]
        + 3 * u * u * v * row["curve"][4 * i + 3]
        + u**3 * nxt[k]
        for i, k in enumerate(keys)
    )


# Cues drive the two scapulae independently in the local rib-cage space.
# The hair is a following chain, the tail anticipates the hip as counterweight.
def pose(key, L, rows, scap, start=None):
    action(key, L, rows)
    clip = new["card_" + key]
    b = clip["bones"]
    times = [r[0] for r in rows]
    for i, side in enumerate("lr"):
        xy = [(q[2 * i], q[2 * i + 1]) for q in scap]
        b["arm_" + side + "_upper"]["translate"] = channel(
            [0] + times + [L], [(0, 0), *xy, (0, 0)], "translate"
        )
    for name, w, lag in [
        ("hair_back_root", -0.28, 0.021),
        ("hair_back_c1", -0.36, 0.04),
        ("hair_back_c2", -0.37, 0.061),
        ("hair_back_c3", -0.28, 0.085),
        ("hair_back_c4", -0.18, 0.110),
        ("hair_back_u1", -0.31, 0.057),
        ("hair_back_u2", -0.33, 0.093),
        ("hair_lower_l1", -0.25, 0.065),
        ("hair_lower_l2", -0.36, 0.083),
        ("tail_1", -0.42, -0.013),
        ("tail_2", -0.33, 0.006),
        ("tail_3", -0.31, 0.02),
        ("tail_4", -0.35, 0.048),
        ("tail_5", -0.55, 0.072),
    ]:
        rest = b[name]["rotate"][0]["value"]
        values = [rest + w * (q[-1] if name.startswith("hair") else q[-2]) for q in rows]
        b[name]["rotate"] = channel(
            [0] + [t + min(lag, (L - times[-1]) * 0.84) for t in times] + [L],
            [rest, *values, rest],
            "rotate",
        )
    if key in ("heavy_predator", "combo_return", "combo_drive"):
        clip["slots"]["arm_r_forearm_sleeve"] = {"attachment": [{"time": 0, "name": "sleeve_palm"}]}
    if key in ("combo_return", "combo_drive"):
        # As the near forearm untucks from its original foreshortened view,
        # let the upper arm acquire projection length, without stretching the blade.
        bend = [max(0, min(1, (r[5] - 95) / 84)) for r in rows]
        b["arm_r_upper"]["scale"] = channel(
            [0] + times + [L], [(1, 1), *[(1 + 0.17 * x, 1 - 0.08 * x) for x in bend], (1, 1)], "scale"
        )
    # Preserve the existing VFX cues. The movement never dispatches a hit.
    peak = 0.195 if key == "heavy_predator" else 0.180 if key == "light_strike" else 0.158
    clip["events"] = [{"time": round(peak - 0.022, 3), "name": "rim_cyan_slash"}]
    if key == "heavy_predator":
        clip["events"].insert(0, {"time": 0.128, "name": "vfx_ghost_snapshot", "string": "cyan|0.57|0.23"})
    # Second and third thrust begin with the preceding loaded stance, not idle.
    if start:
        prev, stamp = start
        for bone, tracks in b.items():
            if bone not in prev["bones"]:
                continue
            for typ, ch in tracks.items():
                if typ not in prev["bones"][bone]:
                    continue
                start_at = signal(stamp, prev["bones"][bone][typ], typ)
                keys = ("value",) if typ == "rotate" else ("x", "y")
                v = [tuple(row[k] for k in keys) for row in ch]
                v[0] = start_at
                tracks[typ] = channel(
                    [r["time"] for r in ch], [x[0] for x in v] if typ == "rotate" else v, typ
                )
    return clip


# Lead with the shoulder and let the point turn up after the wrist.
pose(
    "light_strike",
    0.66,
    [
        (0.068, -21, -8, -24, -18, 18, -7, 7, -9, 1.87, -8),
        (0.116, 23, 7, -34, -33, 6, -6, 1, -4, 5.34, 4),
        (0.142, 56, 12, -45, -33, -12, -14, 13, -2, 7.48, 12),
        (0.18, 94, 6, -55, -21, -25, -9, 8, 5, 7.11, 15),
        (0.236, 97, 7, -46, -9, -17, -10, 12, 7, 2.9, 7),
        (0.306, 79, 9, -32, -8, 5, -9, 5, 4, -1.47, -7),
        (0.424, 54, 7, -30, -6, 17, -12, 0, -3, 0.96, -4),
        (0.513, 21, -3, -15, -8, 7, 0, -2, -5, 4.01, 4),
    ],
    [
        (-9, -6, 8, 4),
        (4, -6, 1, 2),
        (12, -4, -5, -4),
        (15, 0, -8, -4),
        (7, 7, -7, -2),
        (-3, 4, -3, 3),
        (-6, 0, 4, 2),
        (0, 1, 2, 0),
    ],
)

# Compress both knees, then open the arms and drive the leading wrist down.
pose(
    "heavy_predator",
    0.96,
    [
        (0.047, 79, 8, -19, -2, 37, -12, 8, 8, 2.27, -8),
        (0.085, 86, 6, -16, -15, 70, -27, 13, 11, 7.92, -12),
        (0.111, 86, 4, -19, -10, 55, -24, 12, 13, 9.8, -8),
        (0.151, 103, 2, -28, -21, -8, -19, 16, 4, 15.99, 16),
        (0.184, 122, 0, -59, -53, -43, -13, 19, 7, 14.56, 19),
        (0.235, 84, -3, -57, -67, -49, -9, 17, 9, 11.27, 12),
        (0.288, 49, -4, -39, -72, -16, -7, 10, 12, 7.77, 5),
        (0.355, 14, -5, -8, -66, 51, -17, 30, 20, 1.99, -5),
        (0.452, -4, -6, -16, -54, 72, -31, 20, 12, -0.18, -10),
        (0.594, -15, -7, -9, -13, 41, -22, 20, 7, 2.63, -6),
        (0.735, -4, -9, 9, 5, -6, -2, 7, 2, 6.31, 5),
    ],
    [
        (-5, 4, 4, 1),
        (-8, 6, 8, 4),
        (6, -4, 9, 1),
        (13, 1, -2, -2),
        (17, 7, -11, -2),
        (14, -10, -10, -4),
        (4, -8, -6, -5),
        (-5, -7, 6, -6),
        (-9, -6, 12, -3),
        (-7, -5, 8, 0),
        (-3, 2, -4, 3),
    ],
)

# One real hit per clip; each handoff samples the previous guard at .369s.
first = pose(
    "combo_skewer",
    0.51,
    [
        (0.055, -27, -11, 8, -17, 34, -8, 16, 4, 2.6, -9),
        (0.106, 41, 9, -42, -24, -5, -11, 8, 1, 8.49, 7),
        (0.145, 89, 4, -61, -37, -34, -19, 22, 7, 11.65, 16),
        (0.19, 93, 2, -56, -42, -40, -14, 18, 8, 8.31, 12),
        (0.246, 64, 4, -49, -49, -13, -17, 10, 8, 5.09, 4),
        (0.308, 57, 5, -39, -36, -9, -7, 8, 7, -1.33, -7),
        (0.369, 43, 5, -34, -36, 12, -1, 10, 5, 1.44, -6),
    ],
    [
        (-10, -3, 7, 3),
        (7, -2, -1, 2),
        (17, 3, -11, -5),
        (17, 4, -10, -4),
        (4, 0, -4, -4),
        (5, 2, -4, 1),
        (1, 0, -1, 3),
    ],
)
second = pose(
    "combo_return",
    0.52,
    [
        (0.057, 66, 5, -47, -42, 54, -6, 78, 46, 0.05, -10),
        (0.11, -13, -4, 9, -40, 124, -66, 60, 35, 11.46, 3),
        (0.15, -19, -6, 13, -46, 169, -104, 67, 40, 14.91, 11),
        (0.208, -11, -9, 4, -39, 174, -105, 70, 43, 11.51, 9),
        (0.265, -8, -5, 5, -9, 158, -97, 63, 39, 4.18, -3),
        (0.324, 44, 6, -35, -46, 65, -32, 84, 58, 2.12, -9),
        (0.369, 51, 6, -36, -29, -5, -19, 49, 29, 4.78, -6),
    ],
    [
        (15, -6, -9, 6),
        (-10, -5, 17, 0),
        (-11, -5, 27, -13),
        (-10, -4, 28, -14),
        (-8, -4, 25, -13),
        (11, -4, -14, 4),
        (12, 2, -13, 4),
    ],
    start=(first, 0.369),
)
pose(
    "combo_drive",
    0.61,
    [
        (0.06, 58, 7, -38, -22, 12, -15, 40, 21, 3.11, -10),
        (0.107, 85, 6, -51, -29, 135, -70, 54, 33, 11.18, 7),
        (0.151, 115, 4, -60, -36, 165, -96, 62, 42, 13.2, 17),
        (0.203, 120, 3, -57, -41, 167, -95, 60, 45, 13.11, 15),
        (0.272, 85, 3, -57, -45, 143, -74, 54, 37, 10.12, 7),
        (0.349, 48, 8, -42, -31, 66, -26, 37, 18, 1.23, -4),
        (0.42, 7, -5, -5, -20, 13, -7, 7, -1, -3.51, -11),
        (0.486, -8, -6, 1, 5, -7, -3, 3, 1, 0.51, -4),
    ],
    [
        (3, 1, 9, -4),
        (8, 4, 15, -5),
        (18, 5, 24, -10),
        (18, 3, 25, -9),
        (7, -2, 13, -8),
        (2, -3, 3, -5),
        (-4, -7, 3, -4),
        (-5, 1, -2, 4),
    ],
    start=(second, 0.369),
)


# Forward kinematics for the two hems only. Bake the smallest angular correction
# that lifts each star clear of the toe while the hips dip across the lunge.
def axes(x, anim):
    loc = {}
    dirs = {}

    def tx(k, q):
        p = loc[k]
        a, b = dirs[k]
        return p + q.real * a + q.imag * b

    for k, b in bones.items():
        if k not in relevant:
            continue
        data = {t: signal(x, tl, t) for t, tl in anim["bones"].get(k, {}).items()}
        angle = math.radians(b.get("rotation", 0) + data.get("rotate", (0,))[0])
        c = complex(math.cos(angle), math.sin(angle))
        p = complex(b.get("x", 0), b.get("y", 0)) + complex(*data.get("translate", (0, 0)))
        sx, sy = data.get("scale", (1, 1))
        pa = b.get("parent")
        if pa:
            loc[k] = tx(pa, p)
            dirs[k] = (tx(pa, c * sx) - loc[pa], tx(pa, 1j * c * sy) - loc[pa])
        else:
            loc[k] = p
            dirs[k] = (c * sx, 1j * c * sy)
    return loc, dirs, tx


relevant = {k for k in bones if k.startswith(("coat_", "ribbon_"))}
for k in list(relevant):
    while bones[k].get("parent"):
        k = bones[k]["parent"]
        relevant.add(k)
raw = source.read_text(encoding="utf-8-sig").rstrip()
for name in new:
    rig["animations"].pop(name, None)
rig["animations"].update(new)
attack_expression.animate(rig, channel)
attack_motion.animate(rig, channel, signal)
attack_views.animate(rig, channel, signal)

# Apply hem clearance to the final stride, not the neutral template.
old = deepcopy(new)


def ramp(q):
    q = max(0, min(q, 1))
    return q * q * (3 - 2 * q)


def envelope(t, L, an, side):
    # Rear hem and front hem travel in the same gust. A low stance needs the
    # opposite hem to lag behind, without sweeping the pointed shoes.
    sgn = -1 if side == "l" else 1
    keys = [f"coat_{side}_1", f"coat_{side}_2", f"ribbon_{side}_1"]
    loc, _dirs, tx = axes(t, an)
    star = tx(f"ribbon_{side}_3", (3 if side == "l" else -2) - 40j)
    pivot = [loc[k] for k in keys] + [star]
    vec = [j - i for i, j in pairwise(pivot)]
    weights = [0.25, 0.56, 1.0]

    def rotate(a):
        return complex(math.cos(a), math.sin(a))

    def pos(a):
        return pivot[0] + sum(z * rotate(math.radians(a * sgn * w)) for z, w in zip(vec, weights))

    # Keep the front clasp beyond the moving shoe. On a deep lunge
    # the rear hip outruns a fixed stage-space target and the ribbon
    # would flip up behind the shoulder. Let it travel partway with
    # the pelvis, still trailing above the planted heel.
    advance = signal(t, an["bones"]["body_root"]["translate"], "translate")[0]
    step = signal(t, an["bones"]["ik_foot_l"]["translate"], "translate")[0]
    if sgn < 0:
        bound = 221 - 0.45 * max(0.0, advance - 95)
        height = 56 + 0.38 * max(0.0, advance - 95)
    else:
        bound = 209 + step * 0.929
        height = 56 + 0.14 * max(0.0, step - 110)

    def clear(a):
        p = pos(a)
        return min(sgn * p.real - bound, p.imag - height)

    if clear(0) >= 0:
        return 0
    lo = 0
    hi = 89
    for _ in range(11):
        m = (lo + hi) / 2
        if clear(m) >= 0:
            hi = m
        else:
            lo = m
    return (
        sgn
        * hi
        * ramp(min(t if an["bones"]["body_root"]["translate"][0]["y"] == -20 else 0.05, L - t) / 0.045)
    )


for k, an in new.items():
    src = old[k]
    L = src["bones"]["body_root"]["translate"][-1]["time"]
    n = round(L * 64)
    times = [L * i / n for i in range(n + 1)]
    for side in "lr":
        delta = []
        for t in times:
            if (t == 0 and src["bones"]["body_root"]["translate"][0]["y"] == -20) or t == L:
                delta.append(0)
                continue
            z = [envelope(max(0, min(t + dt, L)), L, src, side) for dt in (-0.05, -0.025, 0, 0.025, 0.05)]
            v = sum(w * q for w, q in zip([1, 2, 4, 2, 1], z)) / 10
            delta.append(v * 0.32 + 0.68 * z[2])
        for label, weight in [
            (f"coat_{side}_1", 0.25),
            (f"coat_{side}_2", 0.31),
            (f"ribbon_{side}_1", 0.44),
        ]:
            ch = src["bones"][label]["rotate"]
            an["bones"][label]["rotate"] = channel(
                times, [signal(t, ch, "rotate")[0] + d * weight for d, t in zip(delta, times)], "rotate"
            )

attack_throw.throw(rig, channel)
attack_flip.flip(rig, channel, signal)
attack_sky.sky(rig, channel, signal)
attack_venom.apply(rig, channel, signal)
attack_family.apply(rig, channel, signal)
attack_fit.fit(rig, channel, signal)

# Preserve the signed v1.0.7 arm corrections and Ricochet recovery.
# These were authored after the procedural pass, like the contact cues below.
curves = json.loads(Path(__file__).with_name("reviewed_pose_curves.json").read_text("utf-8"))
for name, bones_by_name in curves.items():
    rig["animations"][name]["bones"].update(bones_by_name)

# Apply last so actions derived from these poses do not inherit the slash
# or idle's live System 1 micro-rig face over their painted action cheeks.
tracks = json.loads(Path(__file__).with_name("idle_and_cut_tracks.json").read_text("utf-8"))
for name, layer in tracks.items():
    clip = rig["animations"][name]
    if name == "idle_loop":
        clip["bones"]["head"]["rotate"] = layer["head"]
        clip.pop("attachments", None)
        slots = clip["slots"]
        bones = clip["bones"]
        # Restore original System 1 micro-rig face on idle_loop (re-enabling live
        # eye-tracking in hakimi_director.gd) with refined playful-confident poise.
        # Keep face_micro_base non-null at alpha=0 so eye-tracking stays active while
        # clean head_face_base porcelain cheek skin renders without edge speckles;
        # seat native hairpin_star_l cleanly over the top-right bangs cutout.
        slots["head_face_base"] = {"attachment": [{"time": 0, "name": "head_face_base"}]}
        slots["face_micro_base"] = {
            "attachment": [{"time": 0, "name": "face_micro_base"}],
            "rgba": [{"time": 0, "color": "ffffff00"}],
        }
        slots["face_native_expr"] = {"attachment": [{"time": 0, "name": None}]}
        slots["hair_bangs_front"] = {"attachment": [{"time": 0, "name": "hair_bangs_front"}]}
        slots["hairpin_star_l"] = {"attachment": [{"time": 0, "name": "hairpin_star_l"}]}
        bones["hairpin_star_l"]["translate"] = channel([0, 2.8], [(-1, -1), (-1, -1)], "translate")
        slots["mouth_rig"] = {"attachment": [{"time": 0, "name": "mouth_01_smirk_fang"}]}
        slots["brow_r"] = {"attachment": [{"time": 0, "name": "brow_r"}]}
        slots["brow_l"] = {"attachment": [{"time": 0, "name": "brow_l"}]}
        slots["neck"] = {"attachment": [{"time": 0, "name": None}]}
        t_close, t_open = 1.97, 2.055
        for side in ("r", "l"):
            for part in ("white", "clip", "iris", "lash_open"):
                slot = f"eye_{side}_{part}"
                slots[slot] = {
                    "attachment": [
                        {"time": 0, "name": slot},
                        {"time": t_close, "name": None},
                        {"time": t_open, "name": slot},
                    ]
                }
            closed = f"eye_{side}_lid_closed"
            slots[closed] = {
                "attachment": [
                    {"time": 0, "name": None},
                    {"time": t_close, "name": closed},
                    {"time": t_open, "name": None},
                ]
            }
        bones["eye_r_iris"] = {
            "translate": channel(
                [0, 0.9, 1.4, 2.2, 2.8],
                [(1.55, 0.2), (1.95, 0.35), (1.55, 0.2), (1.75, 0.35), (1.55, 0.2)],
                "translate",
            )
        }
        bones["eye_l_iris"] = {
            "translate": channel(
                [0, 0.9, 1.4, 2.2, 2.8],
                [(0.75, 0.2), (1.05, 0.32), (0.75, 0.2), (0.9, 0.32), (0.75, 0.2)],
                "translate",
            )
        }
        for side in ("r", "l"):
            bones[f"eye_{side}_lid"] = {
                "scale": channel(
                    [0, 1.4, 1.91, 1.965, 1.97, 2.055, 2.13, 2.8],
                    [(1, 0.94), (1, 0.96), (1, 0.94), (1, 0.35), (1, 1.0), (1, 0.42), (1, 0.94), (1, 0.94)],
                    "scale",
                )
            }
        bones["brow_r"] = {
            "translate": channel(
                [0, 1.4, 1.97, 2.15, 2.8],
                [(-0.2, 1.0), (-0.4, 1.7), (-0.15, 0.3), (-0.2, 1.1), (-0.2, 1.0)],
                "translate",
            ),
            "rotate": channel([0, 1.4, 1.97, 2.15, 2.8], [3.5, 4.8, 2.7, 3.5, 3.5], "rotate"),
        }
        bones["brow_l"] = {
            "translate": channel(
                [0, 1.4, 1.97, 2.15, 2.8],
                [(0.2, 0.85), (0.4, 1.45), (0.15, 0.25), (0.2, 0.95), (0.2, 0.85)],
                "translate",
            ),
            "rotate": channel([0, 1.4, 1.97, 2.15, 2.8], [-3.0, -4.2, -2.2, -3.0, -3.0], "rotate"),
        }
        bones["mouth_rig"] = {
            "translate": channel([0, 1.4, 2.8], [(0.0, 0.45), (0.2, 0.85), (0.0, 0.45)], "translate"),
            "rotate": channel([0, 1.4, 2.8], [2.4, 3.2, 2.4], "rotate"),
            "scale": channel([0, 1.4, 2.8], [(0.96, 0.95), (0.99, 0.98), (0.96, 0.95)], "scale"),
        }
        continue
    for section in ("bones", "slots"):
        clip[section].update(layer[section])
    for event in layer["events"]:
        if event not in clip["events"]:
            clip["events"].append(event)
    clip["events"].sort(key=lambda event: event.get("time", 0))

result = json.dumps(rig, ensure_ascii=False, separators=(",", ":"))
if "--check" in sys.argv:
    if json.loads(raw) != rig:
        sys.exit("Combat clips need rebuilding")
else:
    if len(rig["animations"]) != 87:
        sys.exit("Unexpected source rig")
    source.write_bytes(result.encode())
print("19 combat clips checked")
