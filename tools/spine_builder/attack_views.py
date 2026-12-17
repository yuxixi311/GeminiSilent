"""Additional painted views used only in the five local attack clips.

Viewport independent. The runtime still animates the eyelids, irises, ears,
jewellery, shoulder line, cuffs and wrists separately. All poses are baked.
"""

import math

from attack_expression import CLIPS, grid


# In head space: cap centre and size, near/far eye centres, lip centre,
# brow line roll, hairpin seat. Character right is the pink eye.
FACES = {
    "up": ((0, 32, 142, 146), (13, 21), (43, 19), (27, -6), 11, (57, 77)),
    "low": ((7, 44, 143, 162), (16, 6), (39, 0), (14, -12), -3, (61, 61)),
    "across": ((-1, 33, 146, 150), (-3, 22), (36, 20), (23, -5), 11, (48, 75)),
    "side": ((1, 32, 141, 149), (31, 17), None, (35, -8), 5, (53, 75)),
}
# Turn while the head is moving fastest. Recover to the unmodified setup
# attachments so that a later card can always take over at the hold pose.
VIEWS = [
    ("up", 0.09, 0.38),
    ("low", 0.077, 0.40),
    ("side", 0.090, 0.287),
    ("across", 0.071, 0.291),
    ("side", 0.096, 0.326),
]


def complex_rotation(degrees):
    a = math.radians(degrees)
    return complex(math.cos(a), math.sin(a))


def bind(rig):
    bones = rig["bones"]
    ids = {b["name"]: i for i, b in enumerate(bones)}
    skin = rig["skins"][0]["attachments"]

    def add(label, parent, pos):
        name = "turn4_" + label
        b = dict(name=name, parent=parent, x=pos.real, y=pos.imag, length=5)
        if label.startswith("socket_"):
            b["rotation"] = 180 if label.endswith("_r") else -57
        if name in ids:
            assert bones[ids[name]] == b
        else:
            ids[name] = len(bones)
            bones.append(b)
        return name

    def mesh(slot, art, parent, centre, w, h, roll, pins, alias=None):
        hull, tri, uv = grid(8, 8)
        vertices = []
        for u, v in uv:
            p = centre + complex_rotation(roll) * complex((u - 0.5) * w, (0.5 - v) * h)
            weights = [(joint, f(u, v)) for joint, f in pins if f(u, v) > 0.0001]
            total = sum(x[1] for x in weights)
            if total < 0.9999:
                weights.insert(0, (parent, 1 - total))
            total = sum(x[1] for x in weights)
            vertices.append(len(weights))
            for n, a in weights:
                b = bones[ids[n]]
                d = p if n == parent else p - complex(b["x"], b["y"])
                vertices.extend([ids[n], round(d.real, 5), round(d.imag, 5), round(a / total, 6)])
        key = "turn4_" + (alias or art)
        skin[slot][key] = dict(
            type="mesh",
            path="turn4_" + art,
            width=w,
            height=h,
            uvs=[t for pair in uv for t in pair],
            hull=hull,
            triangles=tri,
            vertices=vertices,
        )

    fringe = add("fringe", "head", 27 + 56j)
    cheek = add("cheek", "head", 17 + 7j)
    for view, (bounds, *_) in FACES.items():
        x, y, w, h = bounds
        mesh(
            "head_face_base",
            "gaze_" + view,
            "head",
            complex(x, y),
            w,
            h,
            0,
            [
                (fringe, lambda u, v: 0.65 * math.sin(math.pi * v) ** 3 * u),
                (cheek, lambda u, v: 0.9 * u * v**3),
            ],
        )
    close = skin["eye_r_lid_closed"]["eye_r_lid_closed"]
    skin["eye_r_lid_closed"]["turn4_wink"] = dict(close, path="eye_r_lid_closed", x=13, y=22, rotation=11)
    ribs = add("ribs", "chest", 5 + 34j)
    seam = add("seam", "chest", -4 - 40j)
    for art, w in (("tunic_turn", 116), ("tunic_front", 124)):
        mesh(
            "torso_chest_bodice",
            art,
            "chest",
            3 + 13j,
            w,
            144,
            0,
            [
                (ribs, lambda u, v: math.sin(math.pi * v) ** 2 * 0.78),
                (seam, lambda u, v: 0.98 * v**4),
            ],
        )
    for side, art, shift, w, h, angle in (
        ("r", "shoulder_near", 26 + 1j, 100, 56, 170),
        ("l", "shoulder_far", 21 - 1j, 65, 82, 123),
    ):
        axis = add("socket_" + side, "chest", -37 + 30j if side == "r" else 31 + 25j)
        cap = add("cap_" + side, axis, 19 + 2j)
        mesh(
            "arm_" + side + "_upper",
            art,
            axis,
            shift,
            w,
            h,
            angle,
            [
                (cap, lambda u, v: 0.55 * math.sin(math.pi * u) * math.sin(math.pi * v)),
            ],
        )
    skin["neck"]["turn4_neck"] = dict(path="turn4_bridge", x=10, y=18, width=53, height=88, rotation=-27)
    skin["neck"]["turn4_high"] = dict(path="turn4_collar", x=9, y=16, width=53, height=88, rotation=-13)
    for side, art, width, height in (("near", "wave", 54, 170), ("far", "wisp", 49, 143)):
        root = "hair_side_lock_" + side
        mesh(
            root,
            art,
            root + "_1",
            1 - (height * 0.45j),
            width,
            height,
            0,
            [
                (root + "_2", lambda u, v: min(0.96, 1.28 * v * v)),
            ],
        )
    for side, centre, wh, roll, cuff in (
        ("r", 15 - 24j, (89, 91), -7, "cuff_open"),
        ("l", 35 - 45j, (145, 89), -49, "cuff_long"),
    ):
        arm = "arm_" + side + "_forearm"
        hem = add("hem_" + side, arm, (30 - 35j) if side == "r" else (66 - 81j))
        mesh(
            arm + "_sleeve",
            cuff,
            arm,
            centre,
            *wh,
            roll,
            [
                (hem, lambda u, v: 0.79 * ((u + v) / 2 if side == "r" else u) ** 2),
            ],
        )
        thumb = add("thumb_" + side, "dagger_" + side, (8 + 3j) if side == "r" else (-18 - 10j))
        near = side == "r"
        mesh(
            "hand_" + side + "_fingers_front",
            "knuckle" if near else "palm",
            "dagger_" + side,
            (8 + 2j) if near else (-22 - 13j),
            46 if near else 41,
            36 if near else 32,
            7 if near else 15,
            [
                (thumb, lambda u, v: 0.65 * u * (1 - v)),
            ],
        )


def anchor_arms(b, length, channel, signal, index):
    # The shoulder opening follows the rib cage, even when the original
    # shoulder controller pulls away in anticipation. Reconstruct the segment
    # from the moving socket to the original elbow, preserving the wrist and blade paths.
    for side in "rl":
        near = side == "r"
        origin = -52.399 + 46.353j if near else 52.399 + 0j
        local = -65.217 - 18.138j if near else 20.073 - 44.257j
        upper = b["arm_" + side + "_upper"]
        count = round(100 * length)
        ts = [length * i / count for i in range(count + 1)]
        pts, turns, lengths = [], [], []
        for t in ts:
            drift = complex(*signal(t, upper["translate"], "translate"))
            phi = signal(t, upper["rotate"], "rotate")[0]
            sx, sy = signal(t, upper["scale"], "scale") if upper.get("scale") else (1.0, 1.0)
            p = origin + drift + complex(local.real * sx, local.imag * sy) * complex_rotation(phi)
            root = -37 + 30j if near else 31 + 25j
            if near and index == 3:
                root = -45 + 32j
            root += drift.real * 0.16 + 1j * drift.imag * 0.09
            d = p - root
            angle = math.degrees(math.atan2(d.imag, d.real))
            if turns:
                angle = turns[-1] + (angle - turns[-1] + 180) % 360 - 180
            root -= -37 + 30j if near else 31 + 25j
            pts.append((root.real, root.imag))
            turns.append(angle)
            lengths.append((max(0.65, abs(d) / (65 if near else 53)), 1.0))
        rest = (180 if turns[0] > 0 else -180) if near else -57
        turns = [p - rest for p in turns]
        b["turn4_socket_" + side] = {
            "translate": channel(ts, pts, "translate"),
            "rotate": channel(ts, turns, "rotate"),
            "scale": channel(ts, lengths, "scale"),
        }


def animate(rig, channel, signal):
    bind(rig)
    for ix, name in enumerate(CLIPS):
        an = rig["animations"][name]
        slots, b = an["slots"], an["bones"]
        view, start, stop = VIEWS[ix]
        _, near, far, lip, roll, pin = FACES[view]
        length = b["body_root"]["translate"][-1]["time"]

        anchor_arms(b, length, channel, signal, ix)

        def change(slot, art, old, a=start, z=stop):
            slots[slot] = {
                "attachment": [
                    {"time": 0, "name": old},
                    {"time": a, "name": art},
                    {"time": z, "name": old},
                ]
            }

        def transfer(bone, kind, delta):
            base = b.setdefault(bone, {}).get(kind, [])
            # Match the key drawing and the per-angle feature offsets in the
            # same tick. Interpolating the earring first sweeps it over the lips.
            points = [0, start - 0.0001, start, start + 0.045, stop - 0.05, stop - 0.0001, stop, length]
            ts = sorted({round(t, 5) for t in points} | {row["time"] for row in base})

            def at(t):
                amount = float(start <= t < stop)
                init = signal(t, base, kind) if base else ((1, 1) if kind == "scale" else (0, 0))
                if kind == "rotate":
                    return init[0] + amount * delta
                return tuple(q + amount * d for q, d in zip(init, delta))

            frames = channel(ts, [at(t) for t in ts], kind)
            for current, following in zip(frames, frames[1:]):
                if following["time"] in (start, stop):
                    current["curve"] = "stepped"
            b[bone][kind] = frames

        change("head_face_base", "turn4_gaze_" + view, "head_face_base")
        change("hair_bangs_front", None, "hair_bangs_front")
        change("face_micro_base", None, "face_micro_base")
        an["drawOrder"] = [
            {"time": 0, "offsets": []},
            {
                "time": start,
                "offsets": [
                    {"slot": "hair_side_lock_far", "offset": -21},
                    {"slot": "hair_side_lock_near", "offset": -21},
                ],
            },
            {"time": stop, "offsets": []},
        ]
        if ix == 0:
            slots["eye_r_lid_closed"]["attachment"][1]["name"] = "turn4_wink"
        change("hair_side_lock_near", "turn4_wave", "hair_side_lock_near")
        change(
            "hair_side_lock_far", "turn4_wisp" if view in ("up", "across") else None, "hair_side_lock_far"
        )
        transfer("hair_side_lock_near_1", "translate", (1, 12))
        transfer("hair_side_lock_far_1", "translate", (4, 4))
        if view == "across":
            transfer("eye_l_lid", "scale", (0.19, 0.02))
            transfer("eye_l_iris", "scale", (0.19, 0.02))
        if not far:
            for suffix in ("clip", "white", "lash_open", "iris"):
                slot = "eye_l_" + suffix
                change(slot, None, slots[slot]["attachment"][0]["name"])
            change("brow_l", None, "action_brow_l")
        for side, pos, old in [("r", near, (8.7, 20.2)), ("l", far, (39.1, 11.9))]:
            if not pos:
                continue
            x, y = pos[0] - old[0], pos[1] - old[1]
            for suffix in ("lid", "iris"):
                bone = "eye_" + side + "_" + suffix
                transfer(bone, "translate", (x, y))
            transfer("eye_" + side + "_lid", "rotate", roll)
            transfer("brow_" + side, "translate", (x - 3, y))
            transfer("brow_" + side, "rotate", roll)
        transfer("mouth_rig", "translate", (lip[0] - 16.5, lip[1] + 9.5))
        transfer("mouth_rig", "rotate", 11 if view == "side" else roll)
        if view == "side":
            transfer("mouth_rig", "scale", (-0.32, -0.19))
        if view == "low":
            transfer("mouth_rig", "scale", (-0.15, -0.12))
        transfer("hairpin_star_l", "translate", (pin[0] - 61.67, pin[1] - 78.6))
        transfer("earring_star_l", "translate", (-60, 16) if view in ("low", "side") else (2, -2))
        transfer("ear_cat_r", "translate", (-4 if view == "across" else 2, 5))
        transfer("hair_bun_r", "translate", (-4, -6))
        direction = (1, -1, -1, 1, -1)[ix]
        for label, strength, lag in [
            ("fringe", 3.7, 0.06),
            ("cheek", 1.4, 0.025),
            ("ribs", 11, 0.0),
            ("seam", -7, -0.02),
            ("cap_l", 3, 0.015),
            ("cap_r", -2.8, 0.012),
            ("hem_l", 8, 0.042),
            ("hem_r", -7, 0.038),
            ("thumb_r", 1.4, 0.008),
            ("thumb_l", -0.95, 0.005),
        ]:
            times = [0, 0.056 + lag, 0.148 + lag, 0.224 + lag, 0.355 + lag, length]
            vals = [0, -0.6, 1, 0.48, -0.28, 0]
            fac = strength * (direction if label in ("fringe", "seam", "ribs", "cheek") else 1)
            b["turn4_" + label] = {
                "translate": channel(times, [(q * fac, q * strength * 0.38) for q in vals], "translate")
            }
        for slot, art in (
            ("neck", "high" if ix in (0, 3) else "neck"),
            ("torso_chest_bodice", "tunic_front" if ix == 3 else "tunic_turn"),
            ("arm_r_upper", "shoulder_near"),
            ("arm_l_upper", "shoulder_far"),
            ("arm_r_forearm_sleeve", "cuff_open"),
            ("arm_l_forearm_sleeve", "cuff_long"),
            ("hand_r_fingers_front", "knuckle"),
            ("hand_l_fingers_front", "palm"),
            ("hand_r_back", None),
            ("hand_l_back", None),
        ):
            # Start every attack with its painted arm. Quick card-to-card
            # transitions and a late repeat must not flash the setup sleeve.
            slots[slot] = {
                "attachment": [
                    {"time": 0, "name": "turn4_" + art if art else None},
                    {"time": round(length - 0.028, 5), "name": slot},
                ]
            }
