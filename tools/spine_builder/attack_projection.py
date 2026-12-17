"""Articulated perspective views for the three attack cards and shared guard."""

import math

from attack_expression import CLIPS

# In the reference the throat, chest star, crossed sash and low V form a
# single line. Let the rib cage rotate under it, but keep the low edge at
# the pelvis. Split on a shared rail so the belt can pass behind the vial.
VIEWS = {
    "guard": (126, 4, 1, 0),
    "lift": (128, 0, 1, 0),
    "coil": (129, 1, 5, 2),
    "dive": (144, 4, 2, -1),
}
TORSO = "torso_chest_bodice"
BELT = "torso_waist_belt"


def garment(rig, rotation):
    from attack_expression import grid

    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]
    for name, (width, bias, centre, lean) in VIEWS.items():
        for top in (True, False):
            start, end = (0, 12) if top else (12, 20)
            hull, tri, uv = grid(12, end - start)
            verts = []
            tex = []
            for u, r in uv:
                v = (start + round(r * (end - start))) / 20
                tex.extend([round(u, 6), v])
                blend = max(0, min(1, (v - 0.34) / 0.58))
                h = blend * blend * (3 - 2 * blend)
                x = (u - 0.5) * width
                if u < 0.5:
                    x += (
                        (17 if name in ("dive", "coil") else 7)
                        * (1 - u * 2) ** 1.4
                        * math.exp(-(((v - 0.26) / 0.17) ** 2))
                    )
                upper = complex(centre + (1 - v) * bias, 34) + rotation(lean) * complex(
                    x, 65 - 260 * v + 8 * v**4
                )
                if name in ("dive", "coil"):
                    upper += complex(-3 * (1 - v), 0)
                # Bend at the ribs. Let the two shoulder seams travel with
                # separate clavicles while keeping the star panels intact.
                lower = complex((u - 0.5) * 123 - 9, 266 - 249 * v)
                if name in ("dive", "coil"):
                    lower += complex((u - 0.5) * 18, -(u - 0.5) * 68) * math.sin(
                        math.pi * (1 - v)
                    )
                w = (1 - h) * (0.145 * math.sin(math.pi * min(1, v / 0.58)) ** 2)
                clav = (
                    (1 - h)
                    * (0.48 * abs(2 * u - 1) ** 3)
                    * math.sin(math.pi * min(1, v / 0.60)) ** 2
                )
                side = "r" if u < 0.5 else "l"
                anchors = [
                    ("hip", lower, h),
                    ("chest", upper, 1 - h - w - clav),
                    ("turn4_ribs", upper - 5 - 34j, w),
                    (
                        "turn4_clavicle_" + side,
                        upper - (-37 + 30j if u < 0.5 else 31 + 25j),
                        clav,
                    ),
                ]
                active = [(n, p, a) for n, p, a in anchors if a > 1e-6]
                verts.append(len(active))
                for n, p, a in active:
                    verts.extend(
                        (ids[n], round(p.real, 5), round(p.imag, 5), round(a, 6))
                    )
            key = "turn10_" + name
            skin[TORSO if top else BELT][key if top else key + "_belt"] = {
                "type": "mesh",
                "path": key,
                "width": width,
                "height": 250,
                "vertices": verts,
                "uvs": tex,
                "triangles": tri,
                "hull": hull,
            }


def upper_arms(rig, rotation):
    from attack_expression import grid

    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]
    for side in "rl":
        near = side == "r"
        socket = "turn4_socket_" + side
        clavicle = "turn4_clavicle_" + side
        shapes = (
            ("brace", 24, 104, 86),
            ("stretch", -7, 105, 62),
            ("pull", -29, 102, 93),
            ("tuck", 38, 82, 77),
        )
        for art, angle, width, height in shapes:
            hull, tri, uv = grid(12, 8)
            vertices = []
            for u, v in uv:
                k = u if not near else 0.80 * u + 0.2 * u**2
                # Tuck the cropped end into the armhole on both sides.
                seal = min(1, u / 0.30)
                p = rotation(angle) * complex(
                    (k - 0.5) * width + 7 * (1 - seal),
                    (0.5 - v) * height * (0.20 + 0.8 * seal),
                )
                p = (31 + (9j if art == "stretch" else 1j) if near else 27) + p * (
                    1 if near else 0.84
                )
                cap = 0.35 * math.sin(math.pi * u) ** 2 * math.sin(math.pi * v) ** 2
                # Seat the inner edge in the armhole. The shoulder follows
                # both the sleeve axis and the torso, never an isolated ball.
                seam = 0.031 * max(0, 1 - u / 0.31) ** 2
                plug = complex(
                    (u - 0.10) * 55 * (1 if not near else -1), (0.45 - v) * 44
                )
                weights = [
                    (socket, p, 1 - cap - seam),
                    ("turn4_cap_" + side, p - 19 - 2j, cap),
                    (clavicle, plug, seam),
                ]
                used = [(n, x, k) for n, x, k in weights if k > 1e-6]
                vertices.append(len(used))
                for n, x, k in used:
                    vertices.extend(
                        [ids[n], round(x.real, 5), round(x.imag, 5), round(k, 6)]
                    )
            key = "turn10_" + art
            skin["arm_" + side + "_upper"][key + "_" + side] = {
                "type": "mesh",
                "path": key,
                "width": width,
                "height": height,
                "vertices": vertices,
                "uvs": [q for pair in uv for q in pair],
                "triangles": tri,
                "hull": hull,
            }


def bend(rig):
    """Map the hand-painted bent view down the same series of cross
    sections as the straight leg. The ankle rail stays inside the sock."""
    from attack_expression import grid

    skin = rig["skins"][0]["attachments"]["leg_l_thigh"]
    mesh = skin["turn9_lead"]
    rails = [
        (0.000, 0.627, 0.000, 0.012),
        (0.152, 0.619, 0.152, 0.018),
        (0.227, 0.619, 0.228, 0.021),
        (0.302, 0.611, 0.304, 0.032),
        (0.341, 0.589, 0.353, 0.047),
        (0.386, 0.548, 0.410, 0.076),
        (0.422, 0.506, 0.489, 0.112),
        (0.453, 0.511, 0.579, 0.130),
        (0.479, 0.521, 0.692, 0.173),
        (0.494, 0.528, 0.779, 0.237),
        (0.503, 0.549, 0.831, 0.308),
        (0.506, 0.565, 0.852, 0.392),
        (0.503, 0.595, 0.835, 0.480),
        (0.486, 0.634, 0.902, 0.586),
        (0.477, 0.760, 0.903, 0.742),
        (0.460, 0.870, 0.881, 0.865),
        (0.451, 0.998, 0.868, 0.998),
    ]
    _, _, uv = grid(8, len(rails) - 1)
    coords = []
    for u, v in uv:
        x0, y0, x1, y1 = rails[round(v * (len(rails) - 1))]
        coords.extend([round(x0 + u * (x1 - x0), 6), round(y0 + u * (y1 - y0), 6)])
    assert len(coords) == len(mesh["uvs"])
    skin["turn10_lunge"] = {**mesh, "uvs": coords, "path": "turn10_lunge"}


REST = {
    TORSO: "turn10_guard",
    BELT: "turn10_guard_belt",
    "leg_l_thigh": "turn9_lead",
    "leg_r_thigh": "turn9_support",
    "pelvis_skirt_ruffle": "turn9_frill",
    "leg_l_shin_sock": "turn9_sock_l",
    "leg_r_shin_sock": "turn9_sock_r",
    "arm_r_upper": "turn10_brace_r",
    "arm_l_upper": "turn10_stretch_l",
    "arm_r_forearm_sleeve": "turn9_cuff_r",
    "arm_l_forearm_sleeve": "turn9_trail_l",
}


def leg(rig, side):
    """Continuous weighted knee. The two bone offsets form the tangents
    of a quadratic curve, with the knee joint as their shared control point.
    Restrict the inside UV rail to keep it clear at a full lunge.
    """
    import math

    from attack_expression import grid

    front = side == "l"
    slot = "leg_" + side + "_thigh"
    shin = "leg_" + side + "_shin"
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    length = rig["bones"][ids[slot]]["length"]
    calf = rig["bones"][ids[shin]]["length"]
    quad = rig["bones"][ids["turn4_quad_" + side]]
    # Normalized V, longitudinal offset relative to the knee, half strip
    # (including the alpha edge), UV centre and radius.
    D = 51 if front else 42
    rows = [
        (0, -length - 32, 57, 0.50, 0.50),
        (0.112, -length + 64, 59, 0.50, 0.50),
        (0.145, -length + 81, 59, 0.50, 0.49),
        (0.175, -length + 100, 57, 0.50, 0.47),
        (0.213, -length + 108, 55, 0.50, 0.41),
        (0.28, -D, 51, 0.50, 0.35),
    ]
    for q in range(1, 8):
        t = q / 8
        rows.append(
            (
                0.28 + 0.19 * t,
                D * (2 * t - 1),
                51 + (15 if front else 8) * math.sin(math.pi * t),
                (0.51, 0.51, 0.51, 0.51, 0.51, 0.50, 0.488)[q - 1] if front else 0.51,
                0.245,
            )
        )
    rows += [
        (0.47, D, 51, 0.46, 0.34),
        (0.54, calf * 0.42, 46, 0.44, 0.36),
        (0.60, calf * 0.51, 46, 0.45, 0.38),
        (0.65, calf * 0.59, 48, 0.45, 0.4),
    ]
    # Opposite offsets of the two joint-local pivots cancel in extension.
    # During flexion the divergence of the bone axes supports the patella
    # and separates the front ridge from the inner fold.
    outside = (0, 2.5, 6.7, 10.95, 13.5, 12.15, 8.5, 4.3, 0)
    inside = (0, -0.45, -0.7, -0.25, 0.75, 0, -0.95, -0.75, 0)
    breadth = (1, 0.96, 0.90, 0.855, 0.82, 0.83, 0.90, 0.96, 1)
    hull, tri, grid_uv = grid(8, len(rows) - 1)
    uv = []
    verts = []
    for a, b in grid_uv:
        v, x, r, centre, radius = rows[round(b * (len(rows) - 1))]
        u = centre + (2 * a - 1) * radius
        uv.extend((round(u, 6), round(v, 6)))
        y = (u - (0.48 if front else 0.49)) * 2 * r
        t = max(0, min(1, (x + D) / (2 * D)))
        # Both local vectors live along the axis of their respective bone.
        up = length + (x if x < -D else -D * (1 - t))
        down = x if x > D else D * t
        if front and 0 < t < 1:
            rail = round(t * 8)
            # Shape from the crease toward the patella.
            blend = min(1, max(0, (u - 0.30) / 0.40))
            y *= breadth[rail]
            ridge = inside[rail] + (outside[rail] - inside[rail]) * blend
            up += ridge / (1 - t)
            down -= ridge / t
        load = (
            0.54
            * min(1, max(0, (-x - D) / 36))
            * math.sin(math.pi * min(v / 0.33, 1)) ** 2
            * u
        )
        anchors = [
            (slot, up, y, 1 - t - load),
            ("turn4_quad_" + side, up - quad["x"], y - quad["y"], load),
            (shin, down, y, t),
        ]
        active = [entry for entry in anchors if entry[-1] > 0.00001]
        verts.append(len(active))
        for bone, dx, dy, w in active:
            verts.extend((ids[bone], round(dx, 5), round(dy, 5), round(w, 6)))
    key = "turn9_lead" if front else "turn9_support"
    rig["skins"][0]["attachments"][slot][key] = {
        "type": "mesh",
        "path": key,
        "width": 114,
        "height": length + calf + 49,
        "vertices": verts,
        "hull": hull,
        "triangles": tri,
        "uvs": uv,
    }


def bind(rig, mesh, rotation):
    garment(rig, rotation)
    upper_arms(rig, rotation)
    folds = rig["skins"][0]["attachments"]["pelvis_skirt_ruffle"]
    folds["turn9_frill"] = {
        **folds["pelvis_skirt_ruffle"],
        "path": "pelvis_skirt_ruffle",
        "height": 89,
        "y": -6,
    }
    for side in "rl":
        near = side == "r"

        def edge(u):
            return min(1, max(0, (u - 0.10) / 0.69))

        def fall(u, v):
            return edge(u) * min(1, max(0, (v - 0.38) / 0.56))

        arm = "arm_" + side + "_forearm"
        angle = -51.34 if near else -51.01
        for name in ("cuff", "trail"):
            opened = name == "cuff"
            mesh(
                arm + "_sleeve",
                name,
                arm,
                rotation(angle)
                * ((23 - 5j if opened else 22 + 2j) if near else 51 - 9j),
                (72 if near else 139) if opened else (83 if near else 123),
                (82 if near else 94) if opened else (122 if near else 84),
                angle + 3,
                [
                    ("turn4_hem_" + side, lambda u, v: edge(u) - fall(u, v)),
                    ("turn4_fall_" + side, fall),
                    (
                        "turn4_fold_" + side,
                        lambda u, v: 0.54 * math.sin(math.pi * u) ** 2 * v,
                    ),
                ],
                alias=name + "_" + side,
            )

        if near:
            rig["skins"][0]["attachments"][arm + "_sleeve"]["turn9_trail_r"]["path"] = (
                "turn9_cuff"
            )
        leg(rig, side)
        # Preserve the master painting from the cuff down, including the
        # hanging star on her right and the dark under-sock on her left.
        sock = "leg_" + side + "_shin_sock"
        art = rig["skins"][0]["attachments"][sock]
        old = art[sock]
        tri = old["triangles"]
        uv = old["uvs"]
        lower = []
        for k in range(0, len(tri), 3):
            face = tri[k : k + 3]
            u, v = [sum(uv[2 * i + j] for i in face) / 3 for j in (0, 1)]
            if v >= (0.339 + 0.45 * u if near else 0.4375):
                lower.extend(face)
        art["turn9_sock_" + side] = {**old, "path": sock, "triangles": lower}
    bend(rig)
    bind_contacts(rig)


def bind_contacts(rig):
    # Three islands using the existing painted shadow. The central shadow
    # stays soft. The contacts follow the ground projection of each foot.
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    for side in "rl":
        key = "turn9_contact_" + side
        item = {
            "name": key,
            "parent": "root",
            "x": -128 if side == "r" else 123,
            "y": 5 if side == "r" else 21,
        }
        if key not in ids:
            ids[key] = len(rig["bones"])
            rig["bones"].append(item)
        else:
            assert rig["bones"][ids[key]] == item
    v, uv, tr = [], [], []
    for name, w, h in (
        ("vfx_ground_shadow", 263, 48),
        ("turn9_contact_r", 121, 24),
        ("turn9_contact_l", 128, 25),
    ):
        base = len(uv) // 2
        for u, t in ((0, 0), (1, 0), (1, 1), (0, 1)):
            uv.extend([u, t])
            v.extend([1, ids[name], (u - 0.5) * w, (0.5 - t) * h, 1.0])
        tr.extend(base + i for i in (0, 1, 2, 0, 2, 3))
    rig["skins"][0]["attachments"]["vfx_ground_shadow"]["turn9_ground"] = {
        "path": "vfx_ground_shadow",
        "type": "mesh",
        "vertices": v,
        "triangles": tr,
        "uvs": uv,
        "hull": 4,
        "width": 263,
        "height": 48,
    }


# Build the garment/leg order from the complete permutation. This preserves
# both the ear ordering and the opposite arm coming forward during the catch.
def depth(rig, frame):
    keys = [s["name"] for s in rig["slots"]]
    placed = {keys.index(x["slot"]) + x["offset"]: x["slot"] for x in frame["offsets"]}
    remaining = iter(k for k in keys if k not in placed.values())
    draw = [placed[i] if i in placed else next(remaining) for i in range(len(keys))]
    lead = ["foot_l_shoe", "leg_l_thigh", "leg_l_shin_sock", "pelvis_skirt_ruffle"]
    draw = [s for s in draw if s not in lead]
    draw.remove("leg_r_shin_sock")
    draw.insert(draw.index("leg_r_thigh") + 1, "leg_r_shin_sock")
    draw.remove("arm_l_upper")
    draw.insert(
        min(draw.index(TORSO), draw.index("arm_l_forearm_sleeve")), "arm_l_upper"
    )
    draw.remove("arm_r_upper")
    draw.insert(draw.index(TORSO), "arm_r_upper")
    draw.remove("hair_bun_r")
    draw.insert(draw.index("arm_r_upper"), "hair_bun_r")
    mark = draw.index("torso_waist_belt")
    draw[mark:mark] = lead
    draw.remove("skirt_front_apron")
    draw.insert(draw.index("torso_waist_belt"), "skirt_front_apron")
    frame["offsets"] = [
        {"slot": key, "offset": draw.index(key) - i}
        for i, key in enumerate(keys)
        if draw.index(key) != i
    ]


def animate(rig, channel, signal):
    for i, clip in enumerate(("idle_loop", *CLIPS)):
        an = rig["animations"][clip]
        slots = an["slots"]
        b = an["bones"]
        for frame in an["drawOrder"]:
            depth(rig, frame)
        slots["vfx_ground_shadow"]["attachment"] = [{"time": 0, "name": "turn9_ground"}]
        if not i:
            continue
        for side in "rl":
            ts = [k["time"] for k in b["ik_foot_" + side]["translate"]]
            shifts, sizes = [], []
            for t in ts:
                x, y = signal(t, b["ik_foot_" + side]["translate"], "translate")
                lift = max(0, min(1, y / 26))
                shifts.append((x if side == "l" else 0.65 * x, 0))
                sizes.append((1 - 0.27 * lift, 1 - 0.51 * lift))
            b["turn9_contact_" + side] = {
                "translate": channel(ts, shifts, "translate"),
                "scale": channel(ts, sizes, "scale"),
            }

        def keyframes(slot, frames, prefix="turn10_", slots=slots):
            start = REST[slot]
            timeline = slots[slot]["attachment"]
            slots[slot]["attachment"] = (
                [{"time": 0, "name": start}]
                + [{"time": t, "name": prefix + name} for t, name in frames]
                + [timeline[-1]]
            )

        body = (
            ((0.128, "lift"), (0.334, "guard")),
            ((0.09, "coil"), (0.14, "dive"), (0.30, "coil"), (0.45, "guard")),
            ((0.094, "coil"), (0.275, "guard")),
            ((0.038, "lift"), (0.266, "guard")),
            ((0.061, "coil"), (0.134, "dive"), (0.254, "coil"), (0.319, "guard")),
        )[i - 1]
        keyframes(TORSO, body)
        keyframes(BELT, [(t, art + "_belt") for t, art in body])
        if i in (2, 5):
            start, end = (0.125, 0.302) if i == 2 else (0.126, 0.265)
            leg_keys = slots["leg_l_thigh"]["attachment"]
            leg_keys[1:1] = [
                {"time": start, "name": "turn10_lunge"},
                {"time": end, "name": REST["leg_l_thigh"]},
            ]
        a, z = (
            (0.08, 0.39),
            (0.084, 0.52),
            (0.084, 0.276),
            (0.07, 0.24),
            (0.09, 0.32),
        )[i - 1]
        pose = ("pull_r", "stretch_r", "pull_r", "tuck_r", "stretch_r")[i - 1]
        keyframes("arm_r_upper", ((a, pose), (z, "brace_r")))
        if i in (2, 4):
            keyframes("arm_l_upper", ((a, "brace_l"), (z, "stretch_l")))
        keyframes("arm_r_forearm_sleeve", ((a, "trail_r"), (z, "cuff_r")), "turn9_")
        if i in (1, 2, 4):
            keyframes(
                "arm_l_forearm_sleeve", ((0.056, "cuff_l"), (z, "trail_l")), "turn9_"
            )
