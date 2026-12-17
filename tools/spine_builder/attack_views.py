"""Painted expressions, collars and hands for the five player attack tracks.

The eyes, mouth and jaw share one view during each turn. Ears, hair, collar,
thumbs and shoulders follow the baked motion independently.
"""

import math

from attack_expression import CLIPS, grid

# Camera left is her rose (right) eye, camera right her gold (left) eye.
# Fit by cranial vault, not chin height. Keep the jaw free to rise and fall.
# Values in head space: centre x, y, width, height.
VIEWS = {
    "a": (0, 39, 137, 140),
    "b": (1, 39, 137, 140),
    "c": (2, 40, 138, 138),
    "d": (1, 39, 137, 141),
    "e": (3, 38, 138, 142),
    "f": (4, 37, 140, 145),
    "g": (-1, 38, 138, 143),
    "h": (2, 38, 139, 142),
    "i": (4, 37, 143, 143),
}

# Lowercase preserves the approved expressions, uppercase
# inserts newly painted turns. The contact pose always uses the original.
LINKS = {
    "a": (0, 39, 139, 140),
    "b": (1, 40, 138, 138),
    "c": (1, 40, 139, 138),
    "d": (2, 39, 139, 141),
    "e": (3, 38, 139, 141),
    "f": (3, 37, 140, 143),
    "g": (-1, 38, 140, 142),
    "h": (1, 38, 140, 142),
    "i": (4, 37, 143, 143),
}


def head_key(key):
    return "turn6_link_" + key.lower() if key.isupper() else "turn5_focus_" + key


# Tease, gather, then three linked beats. A repeat takes the same look back
# through the catch. The last cel of a handoff anticipates the next cut.
# Hold the same painted face during the return/drive handoff, including
# the zero-time frame in which Spine may still sample the previous track.
ACTING = (
    (
        (0, "a"),
        (0.032, "A"),
        (0.064, "b"),
        (0.095, "B"),
        (0.127, "c"),
        (0.268, "B"),
        (0.305, "C"),
        (0.365, "a"),
    ),
    (
        (0, "d"),
        (0.030, "D"),
        (0.062, "e"),
        (0.094, "E"),
        (0.126, "f"),
        (0.304, "E"),
        (0.361, "e"),
        (0.433, "D"),
        (0.505, "d"),
        (0.627, "F"),
        (0.718, "a"),
    ),
    (
        (0, "a"),
        (0.041, "G"),
        (0.080, "h"),
        (0.208, "F"),
        (0.263, "D"),
        (0.312, "d"),
    ),
    ((0, "d"), (0.044, "H"), (0.099, "g"), (0.217, "H"), (0.283, "d")),
    (
        (0, "d"),
        (0.032, "D"),
        (0.063, "e"),
        (0.095, "I"),
        (0.127, "i"),
        (0.243, "I"),
        (0.274, "e"),
        (0.307, "d"),
        (0.425, "F"),
        (0.457, "h"),
        (0.515, "a"),
    ),
)


def complex_rotation(degrees):
    a = math.radians(degrees)
    return complex(math.cos(a), math.sin(a))


def bind(rig):
    bones = rig["bones"]
    ids = {b["name"]: i for i, b in enumerate(bones)}
    skin = rig["skins"][0]["attachments"]

    def add(label, parent, pos):
        name = "turn4_" + label
        b = {"name": name, "parent": parent, "x": pos.real, "y": pos.imag, "length": 5}
        if label.startswith("socket_"):
            b["rotation"] = 180 if label.endswith("_r") else -57
        if name in ids:
            assert bones[ids[name]] == b
        else:
            ids[name] = len(bones)
            bones.append(b)
        return name

    def mesh(slot, art, parent, centre, w, h, roll, pins, alias=None, project=None):
        hull, tri, uv = grid(8, 8)
        vertices = []
        for u, v in uv:
            p = centre + complex_rotation(roll) * complex((u - 0.5) * w, (0.5 - v) * h)
            if project:
                p = project(p, u, v)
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
        prefix = (
            "turn6_"
            if art.startswith(("link_", "body_", "arm", "sleeve"))
            else "turn5_"
            if art.startswith("focus_")
            else "turn4_"
        )
        key = prefix + (alias or art)
        skin[slot][key] = {
            "type": "mesh",
            "path": prefix + art,
            "width": w,
            "height": h,
            "uvs": [t for pair in uv for t in pair],
            "hull": hull,
            "triangles": tri,
            "vertices": vertices,
        }

    fringe = add("fringe", "head", 27 + 56j)
    cheek = add("cheek", "head", 17 + 7j)
    # Migrate earlier attack exports on rebuild without affecting the base rig.
    head = skin["head_face_base"]
    for key in tuple(head):
        if key.startswith("turn4_gaze_"):
            del head[key]
    skin["eye_r_lid_closed"].pop("turn4_wink", None)
    for view, (x, y, w, h) in list(VIEWS.items()) + [(k.upper(), v) for k, v in LINKS.items()]:
        mesh(
            "head_face_base",
            head_key(view)[6:],
            "head",
            complex(x, y),
            w,
            h,
            0,
            [
                (fringe, lambda u, v: 0.70 * math.sin(math.pi * min(1, v * 1.8)) ** 2 * u),
                (cheek, lambda u, v: 0.65 * u * v**4),
            ],
        )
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

    # The throat is painted into the bodice. Seat the hollow of the
    # neck just above the shoulders and pull the back hem down to the belt.
    def bodice(p, u, v):
        return complex(p.real - 4 * v * v, p.imag - 13 * math.sin(math.pi * v) ** 0.72)

    for art, width in (("body_turn", 125), ("body_front", 110)):
        mesh(
            "torso_chest_bodice",
            art,
            "chest",
            4 + 18j,
            width,
            170,
            0,
            [(ribs, lambda u, v: 0.48 * math.sin(math.pi * v) ** 2), (seam, lambda u, v: 0.98 * v**4)],
            project=bodice,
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
    mesh(
        "arm_r_upper",
        "arm",
        "turn4_socket_r",
        31 + 1j,
        101,
        45,
        1,
        [("turn4_cap_r", lambda u, v: 0.64 * math.sin(math.pi * u) * math.sin(math.pi * v))],
    )
    skin["neck"]["turn4_neck"] = {
        "path": "turn4_bridge",
        "x": 10,
        "y": 18,
        "width": 53,
        "height": 88,
        "rotation": -27,
    }
    skin["neck"]["turn4_high"] = {
        "path": "turn4_collar",
        "x": 12,
        "y": 23,
        "width": 55,
        "height": 103,
        "rotation": -18,
    }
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
    # The original back hair leaves a notch where the idle cheeks overlap.
    # Tuck a short return of the existing painted lock behind the jaw.
    mesh("hair_side_lock_far", "wave", "head", -46 - 12j, 38, 91, 28, [], alias="nape")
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
                (hem, lambda u, v, side=side: 0.79 * ((u + v) / 2 if side == "r" else u) ** 2),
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

    # Bind the cuff to the wrist. Elbow and wrist travel independently.
    mesh(
        "arm_r_forearm_sleeve",
        "sleeve",
        "arm_r_forearm",
        complex_rotation(-51.34) * 23,
        65,
        60,
        -51.34,
        [("turn4_hem_r", lambda u, v: u)],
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
            if not near and index == 3:
                root = 46 + 27j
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
        _bind_clip(rig, ix, name, channel, signal)


def _bind_clip(rig, ix, name, channel, signal):
    an = rig["animations"][name]
    slots, b = an["slots"], an["bones"]
    length = b["body_root"]["translate"][-1]["time"]
    stop = round(length - 0.028, 5)
    anchor_arms(b, length, channel, signal, ix)
    setup = {slot["name"]: slot.get("attachment") for slot in rig["slots"]}

    def show(slot, art):
        slots[slot] = {"attachment": [{"time": 0, "name": art}, {"time": stop, "name": setup[slot]}]}

    # No eye clips or setup features may reappear on a painted cheek.
    for slot in setup:
        if slot.startswith(("eye_", "brow_")) or slot in (
            "face_native_expr",
            "face_micro_base",
            "mouth_rig",
            "hair_bangs_front",
        ):
            show(slot, None)
    slots["head_face_base"] = {
        "attachment": [{"time": t, "name": head_key(name)} for t, name in ACTING[ix]]
        + [{"time": stop, "name": setup["head_face_base"]}]
    }
    an["drawOrder"] = [
        {
            "time": 0,
            "offsets": [
                {"slot": "earring_star_l", "offset": -20},
                {"slot": "hair_side_lock_far", "offset": -21},
                {"slot": "hair_side_lock_near", "offset": -21},
            ],
        },
        {"time": stop, "offsets": []},
    ]
    # Front-facing catch: bring the far shoulder through the armhole.
    # Preserve the upper-arm, cuff and grip order as a single unit.
    if ix == 3:
        front = [
            "arm_l_upper",
            "arm_l_forearm_sleeve",
            "hand_l_back",
            "dagger_l",
            "hand_l_fingers_front",
        ]
        order = {slot["name"]: i for i, slot in enumerate(rig["slots"])}
        an["drawOrder"][0]["offsets"][:0] = [
            {"slot": key, "offset": order["torso_chest_bodice"] + i - len(front) + 1 - order[key]}
            for i, key in enumerate(front)
        ]
    show("hair_side_lock_near", "turn4_wave")
    show("hair_side_lock_far", "turn4_nape")

    def seat(key, dx, dy):
        tracks = b.setdefault(key, {})
        base = tracks.get("translate", [])
        ts = sorted({0, stop - 0.0001, stop, length} | {row["time"] for row in base})
        values = []
        for t in ts:
            x, y = signal(t, base, "translate") if base else (0, 0)
            values.append((x + dx, y + dy) if t < stop else (x, y))
        tracks["translate"] = channel(ts, values, "translate")

    seat("head", -14, 9)
    seat("hair_side_lock_near_1", -1, 16)
    seat("hairpin_star_l", -5, -2)
    seat("earring_star_l", 15, 6)
    seat("ear_cat_r", 2, 2)
    seat("ear_cat_l", -6, -6)
    seat("hair_bun_r", 6, 4)
    seat("hair_back_root", 14, 0)

    # Counter the torso lean so both eyes stay on the opponent.
    lift = (0, 9, 3, 0, 10)[ix]
    if lift:
        base = b["head"]["rotate"]
        phase = (0.180, 0.185, 0.159, 0.156, 0.174)[ix]

        def aim(t):
            q = (t - phase) / (0.145 if t < phase else 0.193)
            return 0.5 + 0.5 * math.cos(math.pi * min(1, abs(q)))

        times = [row["time"] for row in base]
        b["head"]["rotate"] = channel(
            times, [row["value"] + lift * aim(t) for t, row in zip(times, base)], "rotate"
        )
    direction = (1, -1, -1, 1, -1)[ix]
    for label, strength, lag in [
        ("fringe", 2.7, 0.06),
        ("cheek", 1.4, 0.025),
        ("ribs", 11, 0.0),
        ("seam", -7, -0.02),
        ("cap_l", 3, 0.015),
        ("cap_r", -2.8, 0.012),
        ("hem_l", 8, 0.042),
        ("thumb_r", 1.4, 0.008),
        ("thumb_l", -0.95, 0.005),
    ]:
        times = [0, 0.056 + lag, 0.148 + lag, 0.224 + lag, 0.355 + lag, length]
        vals = [0, -0.6, 1, 0.48, -0.28, 0]
        fac = strength * (direction if label in ("fringe", "seam", "ribs", "cheek") else 1)
        b["turn4_" + label] = {
            "translate": channel(times, [(q * fac, q * strength * 0.38) for q in vals], "translate")
        }
    b["turn4_hem_r"] = {"translate": b["hand_r"]["translate"]}
    show("neck", None)
    show("torso_chest_bodice", "turn6_body_front" if ix == 3 else "turn6_body_turn")
    show("arm_r_upper", "turn6_arm")
    show("arm_r_forearm_sleeve", "turn6_sleeve")
    for slot, art in (
        ("arm_l_upper", "shoulder_far"),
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
