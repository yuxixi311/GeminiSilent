"""Build five action tracks in the approved 4.2.43 rig. Pass its path and optional --check."""

import json
import sys
from copy import deepcopy
from pathlib import Path

source = Path(sys.argv[1])
rig = json.loads(source.read_text("utf-8-sig"))
bones = {q["name"]: q for q in rig["bones"]}


# Pose beats are local Spine coordinates. Entry and release match the approved
# wear rig. Use non-overshooting Hermite tangents, separate eye/ear anticipation,
# and a delayed falloff along the hair and coat chains.
def channel(times, values, typ):
    names = ("value",) if typ == "rotate" else ("x", "y")
    vals = [(v,) if typ == "rotate" else v for v in values]
    assert len(times) == len(vals) and all(b > a for a, b in zip(times, times[1:]))
    lines = [
        dict(time=round(t, 5), **{n: round(v, 4) for n, v in zip(names, vs)}) for t, vs in zip(times, vals)
    ]
    for col in range(len(names)):
        q = [vs[col] for vs in vals]
        d = [(b - a) / (v - u) for a, b, u, v in zip(q, q[1:], times, times[1:])]
        slopes = [0] + [0 if a * b <= 0 else (2 * a * b) / (a + b) for a, b in zip(d, d[1:])] + [0]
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


base = rig
template = base["animations"]["card_wear_tracking"]
new = {}


def build(name, length, beats, entries, face, expression, blink, openhand, smile, wind):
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
        write(key, values, "translate" if key == "body_root" else "rotate", delay=float(dt[0] if dt else 0))
    for side, sign in [("l", 1), ("r", -1)]:

        def look(k):
            return [vs[k] for vs in expression]

        write("eye_" + side + "_iris", list(zip(look(0), look(1))), "translate", face)
        write("eye_" + side + "_lid", [(1, v) for v in look(2 if side == "l" else 3)], "scale", face)
        write("brow_" + side, [sign * v for v in look(4 if side == "l" else 5)], ts=face)
        write("brow_" + side, [(0, v) for v in look(6 if side == "l" else 7)], "translate", face)
        write("ear_cat_" + side, [sign * v for v in look(8 if side == "l" else 9)], ts=face, delay=0.023)
    for chain, weight in [
        ("hair_back_root", 0.32),
        ("hair_back_c1", 0.52),
        ("hair_back_c2", 0.54),
        ("hair_back_c3", 0.47),
        ("hair_back_c4", 0.41),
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
        ("tail_1", -0.61),
        ("tail_2", -0.44),
        ("tail_3", -0.4),
        ("tail_4", -0.39),
        ("tail_5", -0.41),
    ]:
        lag = 0.027 + (0.026 * int(chain[-1]) if chain[-1].isdigit() else 0.032)
        write(chain, [b[chain]["rotate"][0]["value"] + weight * v for v in wind], delay=lag)
    for k, t in template["slots"].items():
        s[k] = {key: [deepcopy(tl[0])] for key, tl in t.items()}

    def slot(key, t, v):
        s[key]["attachment"].append(dict(time=t, name=v))

    for side, x0, x1, kind in openhand:
        for key in ("dagger_" + side, "hand_" + side + "_back", "hand_" + side + "_fingers_front"):
            slot(key, x0, None)
            slot(key, x1, key)
        key = "hand_" + side + "_swap"
        slot(key, x0, "hand_" + side + "_" + kind)
        slot(key, x1, None)
    if smile:
        slot("mouth_rig", smile[0], "mouth_02_grin_fierce")
        slot("mouth_rig", smile[1], "mouth_01_smirk_fang")
    for sides, t0, t1 in blink:
        for side in sides:
            for k in s:
                if k.startswith("eye_" + side + "_"):
                    closed = k.endswith("_closed")
                    slot(k, t0, k if closed else None)
                    slot(k, t1, None if closed else k)
    new["card_wear_" + name] = {"bones": b, "slots": s}


# The only cues added below are visual.
# Body row: time, root X Y, hip spine chest, neck head, left shoulder-elbow-
# wrist-knife, right shoulder-elbow-wrist-knife, delayed secondary motion.
def action(key, L, rows, face, smile=None, blink=()):
    times = [r[0] for r in rows]
    assert all(len(r) == 17 for r in rows)
    entries = {"body_root": [(r[1], r[2]) for r in rows]}
    keys = (
        "hip",
        "spine_lower",
        "chest/.007",
        "neck",
        "head/-.012",
        "arm_l_upper",
        "arm_l_forearm",
        "hand_l/.005",
        "dagger_l/.005",
        "arm_r_upper",
        "arm_r_forearm",
        "hand_r/.005",
        "dagger_r/.005",
    )
    for i, label in enumerate(keys, 3):
        entries[label] = [q[i] for q in rows]
    build(
        key,
        L,
        times,
        entries,
        [r[0] for r in face],
        [r[1:] for r in face],
        blink,
        [],
        smile,
        [q[-1] for q in rows],
    )
    clip = new.pop("card_wear_" + key)
    new["card_" + key] = clip
    assert not set(clip["bones"]) - bones.keys()
    assert not clip.get("events")
    # Level IK targets remain in place. Only the torso translates.
    for side in "lr":
        for kind, timeline in clip["bones"]["ik_foot_" + side].items():
            for row in timeline:
                assert not any(row.get(q, 0) for q in ("value", "x", "y"))
    assert max(t["time"] for b in clip["bones"].values() for tr in b.values() for t in tr) == L


# Light: spring from a tiny coil. Keep the rear blade low and trailing.
action(
    "light_strike",
    0.66,
    [
        (0.078, -13, -39, 3, 4, 3, -2, -7, -14, -9, 3, 2, 6, -7, 8, -2, -4),
        (0.130, 8, -31, -1, -3, -1, 1, 3, 30, 12, -41, -25, 10, -10, 3, 8, 5),
        (0.180, 45, -34, -4, -5, -6, 7, 15, 75, 6, -49, -27, 18, -16, 10, 19, 9),
        (0.216, 49, -42, -5, -5, -4, 7, 13, 78, 5, -45, -21, 24, -15, 8, 14, 6),
        (0.300, 17, -46, -2, 1, 4, -3, -6, 30, 11, -36, -15, 15, -9, 9, 8, -6),
        (0.439, -9, -27, 2, 3, 2, -2, -3, -10, -7, 7, -2, 12, -5, -9, 1, -3),
    ],
    [
        (0.038, 3, 1, 0.97, 0.94, 2, 5, 2, 1, 1, 4),
        (0.102, 4, 1, 0.80, 0.92, 4, 10, 2, -1, 11, 8),
        (0.154, 4, 1, 1.05, 1.04, -4, 6, 6, 1, -8, -7),
        (0.240, 4, -2, 0.98, 0.76, -4, 8, 6, 1, -3, -6),
        (0.369, 2, 0, 0.84, 0.88, 5, 2, 1, 4, 7, 3),
        (0.506, 2, 1, 1.02, 0.98, -3, 2, 4, 2, -3, -1),
    ],
    smile=(0.140, 0.337),
)

# Predator: shift back onto the heel, lead the explosion with the sternum.
# Keep both edges away from the line of sight until velocity has died down.
action(
    "heavy_predator",
    0.96,
    [
        (0.090, -18, -46, 4, 8, 3, -5, -8, -16, -12, 8, 3, 8, 1, 2, 1, -7),
        (0.186, -46, -98, 7, 9, 6, -10, -19, -36, -20, 22, 0, 18, -12, 10, 3, -10),
        (0.231, -49, -102, 8, 7, 2, -11, -16, -45, -17, 18, 3, 25, -18, 4, 2, -7),
        (0.274, -1, -97, -3, -3, -10, 1, 1, 4, 12, -10, -36, -15, -16, 10, 4, 14),
        (0.320, 96, -99, -11, -14, -10, 12, 16, 106, 2, -66, -38, -42, -19, 19, 8, 19),
        (0.373, 111, -104, -12, -14, -11, 13, 20, 102, 2, -59, -68, -43, -16, 18, 7, 10),
        (0.482, 92, -106, -10, -12, -8, 10, 14, 68, -6, -42, -79, -31, -14, 16, 5, 3),
        (0.613, 44, -79, -5, -4, -4, 3, 4, 13, -7, -17, -42, 4, -12, 11, 1, -11),
        (0.776, -9, -34, 3, 3, 1, -2, -5, -9, -8, 6, 0, 10, 0, -8, -3, -5),
    ],
    [
        (0.067, 3, 1, 0.87, 0.84, 6, 8, 2, 0, 4, 7),
        (0.155, 4, 3, 0.65, 0.73, 12, 13, -1, -1, 17, 16),
        (0.228, 4, 3, 0.66, 0.70, 12, 14, -1, -1, 15, 13),
        (0.286, 4, 2, 1.05, 1.08, 6, 8, 1, 2, -11, -9),
        (0.355, 4, 1, 0.93, 0.97, 8, 11, -1, 1, -13, -10),
        (0.493, 4, 3, 0.79, 0.82, 9, 10, 0, 1, -8, -4),
        (0.644, 3, 1, 0.76, 0.83, 6, 7, 0, 1, 8, 10),
        (0.804, 2, 0, 1.0, 0.99, 1, 2, 2, 1, -3, 2),
    ],
    smile=(0.267, 0.541),
)


# Skewer: each real Attack selects one segment. Never pre-play later blows.
def sequence(rows, face, smile):
    for key, L, i, k, j, h in [
        ("combo_skewer", 0.51, 0, 4, 0, 3),
        ("combo_return", 0.52, 3, 7, 3, 6),
        ("combo_drive", 0.61, 6, 11, 5, 10),
    ]:
        at = rows[i + 1][0]
        aft = 0.158

        def clock(t):
            return round(aft + (t - at) * (0.94 if t < at else 1.04), 5)

        motion = [(clock(r[0]), *r[1:]) for r in rows[i:k]]
        eyes = [(max(0.028, clock(r[0])), *r[1:]) for r in face[j:h]]
        action(key, L, motion, eyes, smile=(0.09, 0.36) if key == "combo_drive" else None)


sequence(
    [
        (0.089, -22, -49, 2, 5, 5, -3, -6, -18, -13, 9, 4, 13, -3, 9, 1, -6),
        (0.190, 54, -66, -5, -8, -5, 6, 9, 70, 4, -56, -38, -17, -11, 7, 3, 8),
        (0.230, 52, -75, -4, -6, -6, 7, 6, 66, 5, -52, -47, 8, -5, 14, 3, 3),
        (0.293, 7, -52, 2, 4, 0, -3, -7, -20, 6, 10, 0, 51, -18, 30, 27, -7),
        (0.380, 75, -68, -7, -6, -7, 9, 13, -30, -7, 23, 7, 98, -36, 65, 43, 13),
        (0.411, 68, -73, -6, -6, -6, 6, 8, -25, -17, 23, 8, 89, -30, 65, 44, 6),
        (0.472, -1, -79, 4, 5, 3, -6, -10, -18, -16, 9, -4, 45, -7, 23, 14, -6),
        (0.560, 100, -93, -9, -12, -8, 11, 12, 92, 0, -63, -40, -31, -15, 13, 6, 15),
        (0.614, 104, -99, -8, -11, -9, 9, 16, 90, 0, -61, -43, -27, -14, 14, 5, 6),
        (0.727, 35, -64, -3, -6, -3, 4, 2, 18, 11, -25, -34, 16, -9, 2, 0, -9),
        (0.834, -6, -34, 1, 3, 1, -1, -4, -8, -7, 3, -4, 8, -6, -6, -4, -4),
    ],
    [
        (0.047, 4, -1, 0.96, 0.88, 6, 4, 0, 2, 4, 7),
        (0.155, 4, -1, 0.86, 0.92, 9, 6, 0, 2, -7, -6),
        (0.238, 3, -1, 0.81, 0.90, 7, 4, 1, 3, 6, 9),
        (0.312, 4, 2, 1.06, 1.02, 0, 4, 5, 3, 6, 5),
        (0.379, 4, 2, 0.91, 0.93, 4, 7, 2, 1, -6, -9),
        (0.453, 4, -1, 0.79, 0.82, 10, 8, 1, 2, 11, 8),
        (0.526, 4, 1, 1.03, 1.06, 4, 6, 3, 2, -10, -9),
        (0.617, 4, 1, 0.90, 0.88, 6, 8, 2, 0, -6, -7),
        (0.733, 2, -1, 0.80, 0.89, 6, 4, 1, 3, 6, 4),
        (0.869, 1, 1, 0.98, 1.01, 2, 1, 1, 2, -1, -3),
    ],
    smile=(0.492, 0.721),
)


# Preserve the original cyan stroke and ghost cues once per real pose.
for key, clip in new.items():
    if key == "card_heavy_predator":

        def retime(t):
            return round(t * 0.61 if t <= 0.32 else 0.1952 + (t - 0.32) * 1.195, 6)

        for tracks in clip["bones"].values():
            for timeline in tracks.values():
                for row in timeline:
                    row["time"] = retime(row["time"])
                    c = row.get("curve", [])
                    for i in range(0, len(c), 2):
                        c[i] = retime(c[i])
        for tracks in clip["slots"].values():
            for timeline in tracks.values():
                for row in timeline:
                    if "time" in row:
                        row["time"] = retime(row["time"])
    peak = 0.195 if key == "card_heavy_predator" else 0.18 if key == "card_light_strike" else 0.158
    clip["events"] = [{"time": round(peak - 0.022, 3), "name": "rim_cyan_slash"}]
    if key == "card_heavy_predator":
        clip["events"].insert(0, {"time": 0.128, "name": "vfx_ghost_snapshot", "string": "cyan|0.57|0.23"})
    assert max(t["time"] for b in clip["bones"].values() for tr in b.values() for t in tr) in [
        0.66,
        0.96,
        0.51,
        0.52,
        0.61,
    ]
raw = source.read_text(encoding="utf-8-sig").rstrip()
for name in new:
    rig["animations"].pop(name, None)
rig["animations"].update(new)
result = json.dumps(rig, ensure_ascii=False, separators=(",", ":"))
if "--check" in sys.argv:
    if json.loads(raw) != rig:
        sys.exit("Combat clips need rebuilding")
else:
    if len(rig["animations"]) != 80:
        sys.exit("Unexpected source rig")
    # Keep bytes of unrelated tracks stable.
    if len(json.loads(raw)["animations"]) == 75:
        assert raw.endswith("}}")
        result = raw[:-2] + "," + json.dumps(new, ensure_ascii=False, separators=(",", ":"))[1:] + "}"
        assert json.loads(result) == rig
    source.write_bytes(result.encode())
print("5 combat clips checked")
