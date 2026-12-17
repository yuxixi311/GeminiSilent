"""Bind independent facial, ear, shoulder and tail accents to existing Spine art.

Additional weights and attachments are used only in the five attack tracks.
The setup pose, old triangles, slot order and texture pages remain intact.
"""

import math
from copy import deepcopy

CLIPS = (
    "card_light_strike",
    "card_heavy_predator",
    "card_combo_skewer",
    "card_combo_return",
    "card_combo_drive",
)

# Each attack has anticipation, contact, follow-through and recovery.
# Seconds, lid opening, iris scale, gaze lift, brow tension, ear layback,
# ear tip curl, jaw opening, crooked smile, tail-tip counter-rotation.
BEATS = (
    [
        (0.055, 1.20, 1.08, 0.4, -0.45, -6, -11, 0.0, 0.3, 3),
        (0.115, 1.09, 1.07, 1.5, -0.7, -9, -5, 0.17, 0.65, 4),
        (0.157, 0.97, 1.05, 1.35, -0.9, -6, 4, 0.68, 0.95, 0),
        (0.231, 0.99, 1.04, 1.03, -0.8, 4, 18, 1.0, 1.0, -7),
        (0.307, 1.08, 1.04, 0.6, -0.56, 1, 5, 0.67, 0.8, -4),
        (0.420, 1.16, 1.06, -0.5, -0.34, -5, -9, 0.12, 0.55, 3),
        (0.530, 1.02, 1.0, 0, 0, 0, 1, 0.0, 0.2, 2),
    ],
    [
        (0.045, 0.78, 0.94, 0.2, 0.47, 15, 11, 0.2, 0, 4),
        (0.098, 0.54, 0.88, 1.0, 0.85, 21, 23, 0.36, 0, 7),
        (0.141, 0.84, 0.79, 1.8, 1.0, 25, 22, 0.57, 0, 5),
        (0.182, 1.15, 0.8, 2.0, 1.1, 29, 14, 0.86, 0, 0),
        (0.245, 0.93, 0.85, 2.5, 1.0, 28, 18, 0.65, 0, -7),
        (0.350, 0.62, 0.92, 1.6, 0.95, 17, 11, 0.3, 0.0, -6),
        (0.520, 0.83, 0.94, 0.7, 0.63, 7, 0, 0.2, 0.12, 5),
        (0.69, 1.00, 1.0, 0, 0.03, -3, -7, 0, 0.32, 2),
    ],
    [
        (0.052, 0.77, 0.95, 0.3, 0.4, 10, 4, 0, 0.18, 2),
        (0.100, 1.14, 0.89, 1.8, 0.73, 16, 10, 0.2, 0.16, 5),
        (0.148, 1.20, 0.92, 1.6, 0.64, 19, 17, 0.3, 0.31, -2),
        (0.221, 1.04, 0.92, 0.4, 0.6, 7, 16, 0.26, 0.5, -6),
        (0.302, 0.77, 0.94, 0.4, 0.43, 5, 3, 0.1, 0.39, -3),
        (0.375, 0.88, 0.97, 0.7, 0.21, 8, -3, 0, 0.3, 2),
    ],
    [
        (0.045, 0.72, 0.91, 0.0, 0.56, 6, -8, 0.1, 0.24, -3),
        (0.098, 0.83, 0.96, -0.1, 0.46, 11, 3, 0.25, 0.42, -4),
        (0.149, 0.71, 0.9, 0.4, 0.48, 16, 12, 0.66, 0.7, 2),
        (0.217, 0.82, 0.94, 1.2, 0.4, 13, 12, 0.39, 0.68, 6),
        (0.300, 0.85, 0.95, 1.6, 0.72, 16, -3, 0.13, 0.44, 2),
        (0.370, 0.95, 0.94, 1.0, 0.44, 13, 1, 0.1, 0.25, -2),
    ],
    [
        (0.050, 0.7, 0.92, 0.6, 0.5, 15, 8, 0.02, 0.35, 3),
        (0.106, 1.02, 0.9, 1.6, 0.72, 22, 14, 0.46, 0.32, 5),
        (0.153, 1.24, 0.86, 1.65, 0.84, 25, 21, 0.91, 0.22, 1),
        (0.219, 1.19, 0.89, 1.35, 0.79, 23, 15, 1.0, 0.13, -6),
        (0.296, 0.91, 0.94, 1.0, 0.71, 16, 12, 0.76, 0.22, -5),
        (0.380, 0.68, 0.96, 0.5, 0.19, 9, 1, 0.3, 0.62, -1),
        (0.460, 1.06, 1.0, 0.1, -0.07, -3, -4, 0.12, 0.6, 3),
    ],
)
LENGTHS = (0.66, 0.96, 0.51, 0.52, 0.61)
DEFORM = "action_"


def ramp(a, b, x):
    u = max(0, min(1, (x - a) / (b - a)))
    return u * u * (3 - 2 * u)


def grid(width, height):
    edges = [(i, 0) for i in range(width)] + [(width, j) for j in range(height)]
    edges += [(i, height) for i in range(width, 0, -1)] + [(0, j) for j in range(height, 0, -1)]
    cells = edges + [(i, j) for j in range(1, height) for i in range(1, width)]
    idx = {p: i for i, p in enumerate(cells)}
    tri = []
    for j in range(height):
        for i in range(width):
            a, b, c, d = [idx[p] for p in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            tri.extend((a, b, c, a, c, d))
    return len(edges), tri, [(i / width, j / height) for i, j in cells]


def bind(rig):
    bones = rig["bones"]
    skin = rig["skins"][0]["attachments"]
    slots = {s["name"]: s["bone"] for s in rig["slots"]}
    ids = {b["name"]: k for k, b in enumerate(bones)}
    driven = {}

    def joint(name, parent, x, y):
        name = DEFORM + name
        item = dict(name=name, parent=parent, x=x, y=y, length=6.0)
        if name in ids:
            assert bones[ids[name]] == item
        else:
            ids[name] = len(bones)
            bones.append(item)
        return name

    def make(slot, art, controls, columns, rows, box=None, part=None):
        # The mesh binds in setup coordinates. UVs always refer to the original atlas.
        parent = slots[slot]
        source = skin[slot].get(art) or skin["face_native_expr"][art]
        hull, tris, uv = grid(columns, rows)
        uvout = []
        verts = []
        for u, v in uv:
            s, t = (u, v) if not box else (box[0] + u * box[2], box[1] + v * box[3])
            if box:
                col = round(u * columns)
                top = (158, 154, 151, 150, 152, 155, 158, 159, 160)[col]
                lower = (163, 167, 168, 169, 169, 170, 171, 171, 163)[col]
                t = (top + (lower - top) * v) / 180
            uvout.extend([round(s, 6), round(t, 6)])
            x = source["x"] + source["width"] * (s - 0.5)
            y = source["y"] + source["height"] * (0.5 - t)
            if box:
                x -= 16.526
                y += 6.449
            pieces = [(n, fn(u, v)) for n, fn in controls if fn(u, v) > 0.00005]
            total = sum(w for _, w in pieces)
            if total < 0.99995:
                pieces.insert(0, (parent, 1 - total))
            total = sum(w for _, w in pieces)
            verts.append(len(pieces))
            for name, w in pieces:
                b = bones[ids[name]]
                verts.extend(
                    (
                        ids[name],
                        round(x - (0 if name == parent else b["x"]), 5),
                        round(y - (0 if name == parent else b["y"]), 5),
                        round(w / total, 6),
                    )
                )
        key = DEFORM + (part or art)
        skin[slot][key] = dict(
            type="mesh",
            path=art,
            uvs=uvout,
            triangles=tris,
            vertices=verts,
            hull=hull,
            width=source["width"],
            height=source["height"],
        )
        if not part:
            driven[slot] = key
        return key

    for side in ("r", "l"):
        near = side == "r"
        ear = "ear_cat_" + side
        bend = joint("pinna_" + side, ear, 0 if near else 12, 14 if near else 6)
        tip = joint("tip_" + side, ear, -1 if near else 21, 42 if near else 18)
        make(
            ear,
            ear,
            [
                (bend, lambda u, v: ramp(0.68, 0.28, v) * (1 - ramp(0.34, 0.035, v))),
                (tip, lambda u, v: ramp(0.34, 0.035, v)),
            ],
            6,
            10,
        )
        brow = "brow_" + side
        inner = joint("brow_" + side, brow, 6 if near else -4, -2)
        make(brow, brow, [(inner, lambda u, v: ramp(0.17, 0.89, u if near else 1 - u))], 5, 3)
        lash = "eye_" + side + "_lash_open"
        canthus = joint("lash_" + side, slots[lash], -8 if near else 6, 9)
        make(
            lash,
            lash,
            [(canthus, lambda u, v: ramp(0.40, 0.96, 1 - u if near else u) * ramp(0.98, 0.35, v))],
            6,
            4,
        )

    a = joint("smile", "mouth_rig", -7.0, -2.0)
    b = joint("corner", "mouth_rig", 8.0, -4.0)
    jaw = joint("jaw", "mouth_rig", 0.0, -5.0)

    def lower(u, v):
        return 0.94 * ramp(0.35, 0.94, v) * (1 - abs(u - 0.5) * 1.4)

    lips = [
        (a, lambda u, v: ramp(0.50, 0.05, u) * (1 - lower(u, v))),
        (b, lambda u, v: ramp(0.50, 0.95, u) * (1 - lower(u, v))),
        (jaw, lower),
    ]
    make("mouth_rig", "mouth_01_smirk_fang", lips, 8, 4, part="smile")
    make("mouth_rig", "mouth_02_grin_fierce", lips, 8, 5, part="laugh")
    # Clenched teeth are in the approved 177 x 180 defiant expression.
    make(
        "mouth_rig",
        "expr_06_low_hp_defiant",
        lips,
        8,
        5,
        (64 / 177, 147 / 180, 52 / 177, 27 / 180),
        part="teeth",
    )
    cuff = joint("deltoid", "arm_r_upper", -28.0, -4.0)
    make("arm_r_upper", "arm_r_upper", [(cuff, lambda u, v: math.sin(math.pi * u) ** 2 * 0.8)], 8, 5)
    # Continue the weighted curl without adding any transform to the old five links.
    curl = joint("tail_curl", "tail_5", -26.0, 55.0)
    tail = deepcopy(skin["tail_cat_full"]["tail_cat_full"])
    weights = iter(tail["vertices"])
    result = []
    for u, v in zip(tail["uvs"][::2], tail["uvs"][1::2]):
        pieces = []
        for _ in range(next(weights)):
            k, x, y, w = [next(weights) for _ in range(4)]
            a = (ramp(0.06, 0.32, u) * ramp(0.57, 0.23, v) * ramp(0.61, 0.40, u)) if k == ids["tail_5"] else 0
            if w * a > 0.0001:
                pieces.append([ids[curl], round(x + 26, 4), round(y - 55, 4), round(w * a, 6)])
            if w * (1.0 - a) > 0.0001:
                pieces.append([k, x, y, round(w * (1.0 - a), 6)])
        result.append(len(pieces))
        for q in pieces:
            result.extend(q)
    tail.update(vertices=result, path="tail_cat_full")
    skin["tail_cat_full"]["action_tail"] = tail
    driven["tail_cat_full"] = "action_tail"
    return driven


# (seconds, forward shoe x/y offset, shoe pitch, trailing heel lift in degrees)
# The second and third thrusts start on the planted foot of the preceding beat.
FOOTWORK = (
    [
        (0, 0, 0, 0, 0),
        (0.051, 0, 0, 0, 0),
        (0.101, 15, 19, 6, 0),
        (0.161, 44, 0, 0, 3),
        (0.224, 44, 0, 0, 8),
        (0.311, 44, 0, 0, 4),
        (0.394, 44, 0, 0, 0),
        (0.470, 19, 15, -6, 0),
        (0.557, 0, 0, 0, 0),
    ],
    [
        (0, 0, 0, 0, 0),
        (0.044, 0, 0, 0, 0),
        (0.104, 33, 36, 9, 0),
        (0.166, 105, 0, 0, 0),
        (0.234, 105, 0, 0, 19),
        (0.326, 105, 0, 0, 17),
        (0.445, 105, 0, 0, 3),
        (0.492, 105, 0, 0, 0),
        (0.582, 58, 25, -8, 0),
        (0.693, 0, 0, 0, 0),
    ],
    [
        (0, 0, 0, 0, 0),
        (0.034, 0, 0, 0, 0),
        (0.09, 29, 17, 5, 0),
        (0.139, 69, 0, 0, 0),
        (0.211, 69, 0, 0, 12),
        (0.311, 69, 0, 0, 2),
        (0.365, 69, 0, 0, 0),
        (0.429, 39, 15, -6, 0),
        (0.503, 0, 0, 0, 0),
    ],
    [
        (0, 69, 0, 0, 0),
        (0.065, 69, 0, 0, 0),
        (0.119, 69, 0, 0, 8),
        (0.184, 69, 0, 0, 12),
        (0.27, 69, 0, 0, 7),
        (0.366, 69, 0, 0, 0),
        (0.439, 34, 16, -5, 0),
        (0.51, 0, 0, 0, 0),
    ],
    [
        (0, 69, 0, 0, 0),
        (0.034, 69, 0, 0, 0),
        (0.087, 99, 21, 6, 0),
        (0.143, 149, 0, 0, 0),
        (0.219, 149, 0, 0, 22),
        (0.282, 149, 0, 0, 14),
        (0.36, 149, 0, 0, 0),
        (0.428, 85, 29, -7, 0),
        (0.502, 0, 0, 0, 0),
    ],
)


def footwork(index, bones, channel):
    steps = FOOTWORK[index] + [(LENGTHS[index], 0, 0, 0, 0)]
    ts, xs, ys, roll, heel = zip(*steps)
    # The toe stays on the ground while the trailing ankle rolls over it.
    pivot = complex(40, -55)
    offsets = []
    for deg in heel:
        a = math.radians(-deg)
        delta = pivot - pivot * complex(math.cos(a), math.sin(a))
        offsets.append((delta.real, delta.imag))
    bones["ik_foot_r"] = {
        "translate": channel(ts, offsets, "translate"),
        "rotate": channel(ts, [-a for a in heel], "rotate"),
    }
    bones["ik_foot_l"] = {
        "translate": channel(ts, list(zip(xs, ys)), "translate"),
        "rotate": channel(ts, roll, "rotate"),
    }


def animate(rig, channel):
    driven = bind(rig)
    for i, name in enumerate(CLIPS):
        clip = rig["animations"][name]
        slots = clip["slots"]
        b = clip["bones"]
        footwork(i, b, channel)

        def swap(slot, *keys):
            slots[slot] = {"attachment": [{"time": t, "name": key} for t, key in keys]}

        for slot, key in driven.items():
            swap(slot, (0.0, key))
        for key in ["face_native_expr", "eye_r_lid_closed", "eye_l_lid_closed"]:
            swap(key, (0.0, None))
        swap("face_micro_base", (0.0, "face_micro_base"))
        for side in ("r", "l"):
            for key in ("white", "clip", "iris"):
                slot = "eye_" + side + "_" + key
                swap(slot, (0.0, slot))
        if i == 0:
            for key in ("white", "clip", "iris", "lash_open"):
                slot = "eye_r_" + key
                art = driven.get(slot, slot)
                swap(slot, (0.0, art), (0.123, None), (0.292, art))
            swap("eye_r_lid_closed", (0.0, None), (0.123, "eye_r_lid_closed"), (0.292, None))
        smile = "action_smile"
        laugh = "action_laugh"
        teeth = "action_teeth"
        swap(
            "mouth_rig",
            *[
                [(0.0, smile), (0.098, laugh), (0.39, smile)],
                [(0.0, smile), (0.05, teeth), (0.54, smile)],
                [(0.0, smile)],
                [(0.0, smile), (0.087, teeth), (0.294, smile)],
                [(0.0, smile), (0.091, laugh), (0.395, smile)],
            ][i],
        )
        neutral = (1.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
        rows = [(0.0, *neutral), *BEATS[i], (LENGTHS[i], *neutral)]

        def key(bone, kind, fn, delay=0.0):
            times = [t + (delay if 0 < t < LENGTHS[i] else 0) for t, *params in rows]
            values = [fn(*params) for t, *params in rows]
            b.setdefault(bone, {})[kind] = channel(times, values, kind)

        for side in ("r", "l"):
            sign = 1 if side == "r" else -1
            near = sign == 1
            for bone in ("eye_" + side + "_lid", "eye_" + side + "_iris", "brow_" + side):
                b[bone] = {}
            key(
                "ear_cat_" + side,
                "rotate",
                lambda lid, iris, gaze, focus, lay, tip, *x: sign * lay * (0.86 if near else 0.68),
            )
            key(
                "action_pinna_" + side,
                "rotate",
                lambda lid, iris, gaze, focus, lay, tip, *x: sign * tip * 0.51,
                0.013,
            )
            key(
                "action_tip_" + side,
                "rotate",
                lambda lid, iris, gaze, focus, lay, tip, *x: sign * tip * 1.08,
                0.025,
            )
            key(
                "action_brow_" + side,
                "translate",
                lambda lid, iris, gaze, focus, *x: (sign * focus * 0.88, -focus * 2.3),
            )
            key(
                "action_lash_" + side,
                "translate",
                lambda lid, iris, gaze, focus, *x: (-sign * focus * 0.48, focus * 2.45),
            )
            key("brow_" + side, "rotate", lambda lid, iris, gaze, focus, *x: -sign * focus * 5.0)
            key(
                "brow_" + side,
                "translate",
                lambda lid, iris, gaze, focus, *x: (sign * focus * 0.5, -focus * 1.8 + (lid - 1.0) * 4),
            )
            key("eye_" + side + "_lid", "scale", lambda lid, *x: (1.0 + (lid - 1.0) * 0.25, lid))
            key("eye_" + side + "_lid", "translate", lambda lid, *x: (0, (1.0 - lid) * 6))
            key("eye_" + side + "_iris", "scale", lambda lid, iris, *x: (iris, iris * 0.45 + 0.55))
            key(
                "eye_" + side + "_iris",
                "translate",
                lambda lid, iris, gaze, focus, *x: (
                    (3.5 if near else 1.7) * min(1.0, (abs(focus) * 2 + abs(gaze) + abs(lid - 1) * 2)),
                    gaze + (lid - 1) * 3.5,
                ),
            )
        b["mouth_rig"] = {}
        key(
            "mouth_rig",
            "scale",
            lambda a, b, c, d, e, f, j, s, t: (1.0 + s * 0.015 - j * 0.04, 1.0 + j * 0.065),
        )
        key("mouth_rig", "translate", lambda a, b, c, d, e, f, j, s, t: (-0.75 * s - 1.1 * j, 0.55 * j))
        key("action_smile", "translate", lambda a, b, c, d, e, f, j, s, t: (-1.7 * s, 2.7 * s - 0.8 * d))
        key(
            "action_corner",
            "translate",
            lambda a, b, c, d, e, f, j, s, t: (-0.5 * s - 0.72 * j, 1.6 * s - 0.5 * d),
        )
        key(
            "action_jaw",
            "translate",
            lambda a, b, c, d, e, f, j, s, t: (j * 0.3, -j * (1.65 if i in (1, 3) else 3.35)),
            0.011,
        )
        key("action_tail_curl", "rotate", lambda *x: x[-1] * 1.55, 0.054)
        key("action_deltoid", "translate", lambda a, b, c, d, e, f, j, s, t: (-0.55 * d, 1.62 * d + 0.65 * j))
