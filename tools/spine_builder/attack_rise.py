"""Continuous bindings for the recovery drawings of Predator.

In each of the two 768 x 1024 panels the arm, chest and waist use the
same projection. Split only at slot boundaries, never at a painted joint.
"""

from attack_expression import grid
from attack_lunge import ease

# Arm, ribs and hip transforms at 280 and 335 ms, in Spine's Y-up basis.
BIND = (
    {
        "chest": (0.7012, 0.7003, 267.2333, -0.7045, 0.697, 426.2089),
        "turn14_sash": (1.0, 0.0048, 194.0637, -0.0048, 1.0, 284.6772),
        "arm_r_upper": (0.9149, 0.3809, 252.9465, -0.3864, 0.9126, 473.5046),
    },
    {
        "chest": (0.878, 0.4631, 199.1347, -0.4659, 0.8727, 460.9153),
        "turn14_sash": (0.9967, -0.0818, 152.1683, 0.0818, 0.9967, 303.317),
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
        # The rear of the armband rolls into the near cuff before the
        # shoulder opens, so the tab does not stick out above the elbow.
        tab = ease((306 - x) / 174) * ease((424 - y) / 126)
        X += 12 * tab
        Y -= 14 * tab
        X += 6 * ease((x - 445) / 218) * ease((690 - y) / 198)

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
    weights = [
        ("chest", 1 - arm - pelvis),
        ("arm_r_upper", arm),
        ("turn14_sash", pelvis),
    ]
    return local_vertex(ids, X, Y, weights, BIND[rising])


def bank(ids, x, y, exiting):
    # The deltoid rolls up sooner on the exit drawing. Align the band
    # and collar independently on the downstroke's rib cage.
    band = ease((492 - x) / 280) * ease((516 - y) / 165)
    lift = (48 if exiting else 4) * band + 30 * (1 - band)
    elbow = ease((363 - x) / 355) * ease((640 - y) / 218)
    inset = 59 if exiting else 70
    u, v = x + 6 + inset * elbow, y + lift + 4 * band
    X, Y, arm = project(u, v, False)
    # Follow the gold piping across the shoulder into the dive.
    turn = ease((x - 183) / 159) * ease((690 - x) / 158)
    turn *= ease((y - 122) / 188) * ease((565 - y) / 167)
    Y += (10 if exiting else 14) * turn
    # Register the small waist star and leading edge of the sash
    # over the pelvis before the shoulder passes the knee.
    star = ease((x - 242) / 204) * ease((776 - x) / 177)
    star *= ease((y - 271) / 190) * ease((795 - y) / 227)
    X -= (6 if exiting else 9) * star
    Y += (4 if exiting else 9) * star
    # Gradually hand the underside of the folded sleeve to the rib cage.
    tip = ease((285 - x) / 220)
    arm = (1 - tip) * arm + tip * ease((523 - y) / 287)
    pelvis = ease((v - 320 - 0.29 * (u - 441)) / 365) * (1 - arm)
    return local_vertex(
        ids,
        X,
        Y,
        [("chest", 1 - arm - pelvis), ("arm_r_upper", arm), ("turn14_sash", pelvis)],
        BIND[0],
    )


def local_vertex(ids, X, Y, weights, transforms):
    result = [0]
    for key, share in weights:
        if share < 0.000001:
            continue
        a, b, c, d, e, f = transforms[key]
        det = a * e - b * d
        local_x = ((X - c) * e - (Y - f) * b) / det
        local_y = ((Y - f) * a - (X - c) * d) / det
        result[0] += 1
        result.extend(
            (
                ids[key],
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


# Reference matrices at 395 ms. Both return drawings share the same
# frame of reference; bind to the actual upper arm, chest and hip to
# let the shoulder blade ease the cuff into its resting width.
RECOVERY = {
    "turn15_scapula": (0.9758, -0.1866, 115.2674, 0.1824, 0.9715, 518.3965),
    "arm_r_upper": (0.9758, -0.1866, 115.2674, 0.1824, 0.9715, 518.3965),
    "turn15_sternum": (0.952, 0.284, 140.9671, -0.2858, 0.9463, 482.3716),
    "hip": (0.993, -0.1184, 111.6191, 0.1184, 0.993, 317.8455),
}


def recover(ids, x, y, second):
    # Register on the high collar, keeping the armhole behind the white
    # cuff and letting the outer edge widen towards the resting pose.
    u = x + (20 if second else 0) - 500
    v = y - 110
    sleeve = ease((-u - 102) / 225) * ease((620 - y) / 135)
    ribs = ease((y - 123) / 206) * ease((637 - y) / 165)
    hip = ease((y - 355) / 321) * (1 - sleeve)
    X = 169 + 0.333 * u - 0.083 * v + (23 if second else 29) * sleeve
    Y = 565 - 0.335 * v - 0.065 * u + (20 if second else 1) * sleeve
    X -= (18 if second else 10) * ribs * (1 - sleeve)
    Y -= (5 if second else 11) * ease((501 - y) / 180) * ease((y - 96) / 110)
    # Keep the sleeve's white band outside the crook of the elbow
    # throughout the rotation. Transfer the load to the shoulder cap.
    outside = ease((395 - x) / 152) * ease((473 - y) / 157)
    if second:
        tip = ease((221 - x) / 98)
        X -= 6 * tip * outside
        Y += (8 * tip - 4) * outside
        Y -= 6 * ribs * ease((x - 405) / 153)
        X -= 8 * ribs * ease((x - 440) / 242)
    else:
        X -= 5 * outside
        Y += 9 * outside
        cap = ease((454 - x) / 153) * ease((x - 186) / 106) * ease((382 - y) / 148)
        X += cap
        Y -= 3 * cap
        # Keep the band seated under the near side of the sleeve.
        X -= 4 * ease((268 - x) / 135) * ease((615 - y) / 119)
        Y -= 3 * ease((252 - x) / 140) * ease((610 - y) / 108)
    X += (-16 if second else 4) * hip
    Y -= (7 if second else 12) * hip
    X += 0.14 * max(370 - x, 0) * ease((y - 545) / 246)
    Y += 0.075 * max(y - 663, 0)
    # Let the inset rotate into place before the sash catches up.
    # Compensate for the registration difference at the two collar stars.
    front = ease((x - 338) / 157)
    X += (12 if second else -2) * front
    Y += (4 if second else 3) * front
    rolling = sleeve * ease((281 - x) / 107) if second else 0
    return local_vertex(
        ids,
        X,
        Y,
        (
            ("turn15_scapula", rolling),
            ("arm_r_upper", sleeve - rolling),
            ("turn15_sternum", 1 - sleeve - hip),
            ("hip", hip),
        ),
        RECOVERY,
    )


def rise(rig, channel):
    if not any(b["name"] == "turn14_sash" for b in rig["bones"]):
        rig["bones"].append({"name": "turn14_sash", "parent": "hip"})
    for key, parent in (("turn15_scapula", "arm_r_upper"), ("turn15_sternum", "chest")):
        if not any(b["name"] == key for b in rig["bones"]):
            rig["bones"].append({"name": key, "parent": parent})
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]
    clip = rig["animations"]["card_heavy_predator"]
    # Roll through the flanking poses before and after the cut. These
    # controls share their parents' bind transforms. Keep the seam vertex
    # weights identical on the three layers, including the hip edge.
    for slot, suffix in (
        ("arm_r_upper", "_r"),
        ("torso_chest_bodice", ""),
        ("torso_waist_belt", "_belt"),
    ):
        vertices = skin[slot]["turn12_dive" + suffix]["vertices"]
        i = 0
        while i < len(vertices):
            end = i + 1 + 4 * vertices[i]
            for j in range(i + 1, end, 4):
                if vertices[j] == ids["arm_r_upper"]:
                    vertices[j] = ids["turn15_scapula"]
                elif vertices[j] == ids["chest"]:
                    vertices[j] = ids["turn15_sternum"]
            i = end
    clip["bones"]["turn14_sash"] = {
        "translate": channel(
            [
                0,
                0.120,
                0.145,
                0.155,
                0.22,
                0.244,
                0.255,
                0.28,
                0.31,
                0.335,
                0.36,
                0.385,
                0.42,
                0.96,
            ],
            [
                (0, 0),
                (-6, 12),
                (-4, 4),
                (-3, 1),
                (0, 0),
                (0, 2),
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
            [
                0,
                0.120,
                0.140,
                0.155,
                0.165,
                0.206,
                0.24,
                0.257,
                0.290,
                0.308,
                0.32,
                0.337,
                0.35,
                0.374,
                0.394,
                0.406,
                0.424,
                0.455,
                0.96,
            ],
            [
                (0, 0),
                (-13, 8),
                (-5, 4),
                (-1, 1),
                (0, 0),
                (0, 0),
                (-1, 1),
                (0, 0),
                (0, 0),
                (-4, -8),
                (-3, -5),
                (0, 0),
                (0, 0),
                (8, -6),
                (0, 0),
                (0, 0),
                (-2, 7),
                (0, 0),
                (0, 0),
            ],
            "translate",
        )
    }
    clip["bones"]["turn15_sternum"] = {
        "translate": channel(
            [
                0,
                0.120,
                0.140,
                0.155,
                0.171,
                0.218,
                0.257,
                0.29,
                0.337,
                0.354,
                0.374,
                0.394,
                0.424,
                0.45,
                0.96,
            ],
            [
                (0, 0),
                (-17, 1),
                (-8, -2),
                (-3, -1),
                (0, 0),
                (0, 0),
                (0, -4),
                (0, 0),
                (0, 0),
                (1, -1),
                (3, -4),
                (-4, -4),
                (-10, -3),
                (0, 0),
                (0, 0),
            ],
            "translate",
        )
    }
    for slot, suffix, x0, x1, y0, y1 in [
        ("arm_r_upper", "_r", 0, 9, 0, 20),
        ("torso_chest_bodice", "", 9, 24, 0, 20),
        ("torso_waist_belt", "_belt", 0, 24, 20, 32),
    ]:
        for rising, name, project_vertex in (
            (0, "turn18_bank", bank),
            (1, "turn18_wheel", bank),
            (0, "turn14_roll", bind),
            (1, "turn14_rise", bind),
            (0, "turn15_press", bridge),
            (1, "turn15_open", bridge),
            (0, "turn16_draw", recover),
            (1, "turn16_settle", recover),
        ):
            # Move the split above the waist so that the front tabard
            # covers the seam when the ribs turn towards the knee.
            ya = 16 if y0 == 20 and project_vertex is bank else y0
            yb = 16 if y1 == 20 and project_vertex is bank else y1
            hull, tri, uv = grid(x1 - x0, yb - ya)
            vertices = []
            tex = []
            for u, v in uv:
                x = x0 + round(u * (x1 - x0))
                y = ya + round(v * (yb - ya))
                point = project_vertex(ids, x * 32, y * 32, rising)
                if name == "turn18_bank" or (
                    rising and project_vertex not in (recover, bank)
                ):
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
        # Balance the skin in the dive and first rise against both
        # neighbouring angles. Keep the shared face and hand untouched.
        skin[slot]["turn12_dive" + suffix]["color"] = "fff1eaff"
        skin[slot]["turn15_press" + suffix]["color"] = "fff8f4ff"
        keys = clip["slots"][slot]["attachment"]
        assert keys[2]["name"] == "turn12_dive" + suffix
        keys[2:5] = [
            {"time": time, "name": key + suffix}
            for time, key in (
                (0.120, "turn18_bank"),
                (0.155, "turn12_dive"),
                (0.244, "turn18_wheel"),
                (0.273, "turn14_roll"),
                (0.29, "turn15_press"),
                (0.308, "turn15_open"),
                (0.337, "turn14_rise"),
                (0.374, "turn16_draw"),
                (0.394, "turn16_settle"),
                (0.424, "turn11_guard"),
            )
        ]

    # Keep the tabard visible in front of the gathered lining.
    first = clip["drawOrder"][0]
    first["offsets"] = [
        k
        for k in first["offsets"]
        if k["slot"] not in ("skirt_front_apron", "torso_waist_belt")
    ]
