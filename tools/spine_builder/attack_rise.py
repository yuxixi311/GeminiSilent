"""Continuous bindings for the two recovery drawings of Predator.

In each of the two 768 x 1024 panels the arm, chest and waist use the
same projection. Split only at slot boundaries, never at a painted joint.
"""

from attack_expression import grid
from attack_lunge import ease

# Arm, ribs and hip transforms at 280 and 335 ms, in Spine's Y-up basis.
BIND = (
    {
        "chest": (0.7012, 0.7003, 267.2333, -0.7045, 0.697, 426.2089),
        "hip": (1.0, 0.0048, 194.0637, -0.0048, 1.0, 284.6772),
        "arm_r_upper": (0.9149, 0.3809, 252.9465, -0.3864, 0.9126, 473.5046),
    },
    {
        "chest": (0.878, 0.4631, 199.1347, -0.4659, 0.8727, 460.9153),
        "hip": (0.9967, -0.0818, 152.1683, 0.0818, 0.9967, 303.317),
        "arm_r_upper": (0.9898, 0.0752, 178.4092, -0.0799, 0.9861, 501.2702),
    },
)


def project(x, y, rising):
    # Follow the armband round the deltoid and turn the inset star with
    # the breastbone. Let the rear frill fan out over the supporting leg.
    if rising:
        arm = ease((365 - x) / 251) * ease((556 - y) / 151)
        X = 244 + 0.35 * (x - 508) - 0.119 * (y - 126) + 27 * arm
        Y = 537 - 0.341 * (y - 126) - 0.098 * (x - 508) + 16 * arm
        X -= 16 * ease((x - 412) / 147) * ease((y - 148) / 174) * ease((576 - y) / 200)
        Y -= 14 * ease((x - 250) / 99) * ease((y - 180) / 98) * ease((391 - y) / 133)
        X += 11 * ease((y - 551) / 200)
        Y -= 15 * ease((y - 522) / 219) * ease((527 - x) / 330)
    else:
        arm = ease((469 - x) / 270) * ease((456 - y) / 163)
        X = 326 + 0.337 * (x - 628) - 0.07 * (y - 185) + 17 * arm
        Y = 485 - 0.334 * (y - 185) - 0.029 * (x - 628) + 11 * arm
        X -= 14 * ease((x - 399) / 214) * ease((y - 171) / 197) * ease((697 - y) / 203)
        Y -= 10 * ease((x - 401) / 210) * ease((y - 188) / 148) * ease((646 - y) / 240)
        Y -= 19 * ease((y - 480) / 248) * ease((519 - x) / 363)
    if rising:
        Y -= 8 * ease((512 - y) / 198) * ease((494 - x) / 119)
        X -= 15 * arm
    else:
        Y += 7 * ease((480 - y) / 203)
        X -= 6 * arm
    weight = ease((y - 470) / 260)
    X += (5 if rising else -6) * weight
    Y += (-7 if rising else 6) * weight
    # Seat the underside of each flounce behind the original skirt.
    # The near edge tucks in as the pelvis rolls back.
    q = ease((y - 456) / 350)
    X += q * (0.26 if rising else 0.075) * max(0, 407 - x)
    Y -= q * (0.089 if rising else 0) * max(0, 380 - x)
    Y += q * (0.035 if rising else 0.08) * max(0, y - 656)
    return X, Y, arm


def bind(ids, x, y, rising):
    X, Y, arm = project(x, y, rising)
    pelvis = ease((y - 320 - 0.29 * (x - 441)) / 365) * (1 - arm)
    weights = [("chest", 1 - arm - pelvis), ("arm_r_upper", arm), ("hip", pelvis)]
    result = [0]
    for key, share in weights:
        if share < 0.000001:
            continue
        a, b, c, d, e, f = BIND[rising][key]
        det = a * e - b * d
        local_x = ((X - c) * e - (Y - f) * b) / det
        local_y = ((Y - f) * a - (X - c) * d) / det
        result[0] += 1
        result.extend(
            (
                ids["turn14_sash" if key == "hip" else key],
                round(local_x, 5),
                round(local_y, 5),
                round(share, 6),
            )
        )
    return result


def bridge(ids, x, y, second):
    # Register both new drawings on the armband, breastbone and belt
    # of the neighbouring plates. The ribs lead, the sash rolls later.
    tip = ease((410 - x) / 245)
    arm = tip * ease((645 - y) / 166)
    torso = ease((x - 274) / 251) * ease((724 - y) / 222)
    if second:
        x0, y0 = (
            x + 98 * torso - 24 * arm,
            y + 72 * torso - 189 * arm + 11 * ease((391 - y) / 175),
        )
        x1, y1 = x + 9 * torso, y - 13 * torso + 13 * ease((396 - y) / 220)
        amount = 0.70
    else:
        x0, y0 = x - 6 * torso - 11 * arm, y - 6 * torso - 87 * arm
        x1, y1 = x - 101 * torso + 14 * arm, y - 94 * torso + 100 * arm
        amount = 0.33
    values = {}
    for index, (u, v, ratio) in enumerate(((x0, y0, 1 - amount), (x1, y1, amount))):
        data = iter(bind(ids, u, v, index))
        for _ in range(next(data)):
            bn, dx, dy, w = (next(data) for _ in range(4))
            point = values.setdefault(bn, [0.0, 0.0, 0.0])
            point[0] += dx * w * ratio
            point[1] += dy * w * ratio
            point[2] += w * ratio
    result = [0]
    for bn, (a, b, w) in values.items():
        if w < 1e-6:
            continue
        result[0] += 1
        result.extend((bn, round(a / w, 5), round(b / w, 5), round(w, 6)))
    return result


def rise(rig, channel):
    if not any(b["name"] == "turn14_sash" for b in rig["bones"]):
        rig["bones"].append({"name": "turn14_sash", "parent": "hip"})
    for key, parent in (("turn15_scapula", "arm_r_upper"), ("turn15_sternum", "chest")):
        if not any(b["name"] == key for b in rig["bones"]):
            rig["bones"].append({"name": key, "parent": parent})
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]
    clip = rig["animations"]["card_heavy_predator"]
    clip["bones"]["turn14_sash"] = {
        "translate": channel(
            [0, 0.22, 0.255, 0.28, 0.31, 0.335, 0.36, 0.385, 0.42, 0.96],
            [
                (0, 0),
                (0, 0),
                (3, -4),
                (-4, 1),
                (-8, 4),
                (-14, 6),
                (-20, 10),
                (-24, 7),
                (0, 0),
                (0, 0),
            ],
            "translate",
        )
    }
    # In the first part of the recovery the armband leads the deltoid.
    # At the end it settles onto the resting arm before the weight shifts.
    clip["bones"]["turn15_scapula"] = {
        "translate": channel(
            [0, 0.290, 0.308, 0.32, 0.337, 0.35, 0.384, 0.396, 0.418, 0.96],
            [
                (0, 0),
                (0, 0),
                (-4, -8),
                (-3, -5),
                (0, 0),
                (0, 0),
                (11, -10),
                (13, -13),
                (0, 0),
                (0, 0),
            ],
            "translate",
        )
    }
    clip["bones"]["turn15_sternum"] = {
        "translate": channel(
            [0, 0.337, 0.354, 0.383, 0.396, 0.418, 0.96],
            [(0, 0), (0, 0), (1, -1), (3, -5), (5, -6), (0, 0), (0, 0)],
            "translate",
        )
    }
    for slot, suffix, x0, x1, y0, y1 in [
        ("arm_r_upper", "_r", 0, 9, 0, 20),
        ("torso_chest_bodice", "", 9, 24, 0, 20),
        ("torso_waist_belt", "_belt", 0, 24, 20, 32),
    ]:
        hull, tri, uv = grid(x1 - x0, y1 - y0)
        for rising, name, project_vertex in (
            (0, "turn14_roll", bind),
            (1, "turn14_rise", bind),
            (0, "turn15_press", bridge),
            (1, "turn15_open", bridge),
        ):
            vertices = []
            tex = []
            for u, v in uv:
                x = x0 + round(u * (x1 - x0))
                y = y0 + round(v * (y1 - y0))
                point = project_vertex(ids, x * 32, y * 32, rising)
                if rising:
                    for i in range(1, len(point), 4):
                        if point[i] == ids["arm_r_upper"]:
                            point[i] = ids["turn15_scapula"]
                        elif point[i] == ids["chest"]:
                            point[i] = ids["turn15_sternum"]
                vertices.extend(point)
                tex.extend((round(x / 24, 7), round(y / 32, 7)))
            skin[slot][name + suffix] = {
                "type": "mesh",
                "path": name,
                "width": 768,
                "height": 1024,
                "hull": hull,
                "triangles": tri,
                "uvs": tex,
                "vertices": vertices,
            }
        keys = clip["slots"][slot]["attachment"]
        assert keys[2]["name"] == "turn12_dive" + suffix
        keys[3:5] = [
            {"time": time, "name": key + suffix}
            for time, key in (
                (0.257, "turn14_roll"),
                (0.29, "turn15_press"),
                (0.308, "turn15_open"),
                (0.337, "turn14_rise"),
                (0.396, "turn11_guard"),
            )
        ]

    # Keep the tabard visible in front of the gathered lining.
    first = clip["drawOrder"][0]
    first["offsets"] = [
        k
        for k in first["offsets"]
        if k["slot"] not in ("skirt_front_apron", "torso_waist_belt")
    ]
