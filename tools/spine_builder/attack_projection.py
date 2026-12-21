"""Articulated perspective views for the three attack cards and shared guard."""

import math

from attack_expression import CLIPS

TORSO = "torso_chest_bodice"
BELT = "torso_waist_belt"


# Pixel landmarks in the original drawing, measured from the top left.
# Each pose has one continuous painting, including the near deltoid, the
# underarm fold and the white band. Its three mesh partitions share edges.
ARC = {
    # Atlas bounds, collar, low waist star, shoulder, end of armband
    "guard": ((116, 25, 458, 592), (403, 36), (485, 525), (304, 154), (157, 375)),
    "lift": ((707, 41, 527, 575), (1071, 57), (1086, 534), (948, 146), (740, 293)),
    "coil": ((52, 694, 575, 553), (528, 710), (399, 1181), (378, 802), (67, 837)),
    "dive": ((671, 690, 547, 556), (1142, 750), (843, 1184), (985, 782), (686, 743)),
}


def continuous(rig):
    from attack_expression import grid

    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]

    def xy(x, y):
        return x - 1j * y

    def bind_view(name, box, collar, waist, shoulder, end):
        x, y, w, h = box
        axis = xy(*waist) - xy(*collar)

        def on_chest(point):
            z = (point - xy(*collar)) * (-205j) / axis
            return complex(
                3 + z.real * 0.99, 82 + z.imag + 10 * max(0, 1 + z.imag / 35)
            )

        joint = on_chest(xy(*shoulder))
        reach = on_chest(xy(*end)) - joint

        # Bind along the axis of the drawing, not the screen vertical.
        def vertex(u, v):
            p = on_chest(xy(x + w * u, y + h * v))
            a = (p - joint) / reach
            length = abs(reach)
            s = a.real
            d = a.imag * length
            # The armhole is at the far edge of the rib cage. The free
            # part of the sleeve follows the upper arm up to the elbow.
            elbow = -65.217 - 18.138j
            along = elbow / abs(elbow)
            arm = (
                s * {"guard": 73, "lift": 78, "coil": 88, "dive": 97}[name] + 1j * d
            ) * along
            # Taper across the deltoid, keeping the crease under the raised
            # arm clear. The transparent gap below the cuff separates its
            # arc from the garment on the far side of the waist.
            left, span, low = {
                "guard": (340, 116, 396),
                "lift": (992, 171, 332),
                "coil": (364, 230, 918),
                "dive": (1030, 148, 861),
            }[name]
            arm_weight = min(1, max(0, (left - x - w * u) / span))
            taper = 980 if name == "coil" else 258
            arm_weight *= max(0, min(1, (low + taper - y - v * h) / taper))
            # Preserve the cross section of the biceps during a high
            # backswing by sharing the flexion with the scapula.
            offset = (-44 + 26j) + arm * complex(0.967, 0.25)
            hold = {"guard": 0.37, "lift": 0.45, "coil": 0.43, "dive": 0.10}[name]
            reduced = arm_weight * (1 - hold)
            chest = p + (offset - p) * (arm_weight - reduced) / (1 - reduced)
            arm_weight = reduced
            t = max(0, min(1, (28 - p.imag) / 161))
            hip_weight = t * t * (3 - 2 * t) * (1 - arm_weight)
            hip = complex(p.real * 1.11 + 10, p.imag + 167)
            pts = [
                ("chest", chest, 1 - hip_weight - arm_weight),
                ("hip", hip, hip_weight),
                ("arm_r_upper", arm, arm_weight),
            ]
            used = [(n, z, k) for n, z, k in pts if k > 1.0e-6]
            vs = [len(used)]
            for n, z, k in used:
                vs.extend([ids[n], round(z.real, 5), round(z.imag, 5), round(k, 6)])
            return vs

        path = "turn11_" + name
        for slot, suffix, x0, x1, y0, y1 in [
            (TORSO, "", 7, 24, 0, 18),
            ("arm_r_upper", "_r", 0, 7, 0, 18),
            (BELT, "_belt", 0, 24, 18, 24),
        ]:
            hull, tri, uv = grid(x1 - x0, y1 - y0)
            tex = []
            vertices = []
            for a, b in uv:
                u = (x0 + round(a * (x1 - x0))) / 24
                v = (y0 + round(b * (y1 - y0))) / 24
                tex.extend((round(u, 7), round(v, 7)))
                vertices.extend(vertex(u, v))
            skin[slot][path + suffix] = {
                "type": "mesh",
                "path": path,
                "width": w,
                "height": h,
                "uvs": tex,
                "vertices": vertices,
                "triangles": tri,
                "hull": hull,
            }

    for name, data in ARC.items():
        bind_view(name, *data)


def follow_through(b, channel):
    # In the low cut the rear elbow travels back as the front knee
    # takes the load. Keep the hand, blade and deep cuff together.
    ts = [
        0,
        0.086,
        0.115,
        0.154,
        0.187,
        0.216,
        0.260,
        0.338,
        0.50,
        b["arm_r_forearm"]["rotate"][-1]["time"],
    ]
    sweep = [0, 0, 0.18, 0.81, 1, 0.95, 0.53, 0.09, 0, 0]
    b["arm_r_forearm"]["translate"] = channel(
        ts, [(-17 * k, -4 * k) for k in sweep], "translate"
    )


def draw_elbow(b, channel):
    # Pull the elbow into the band before the finishing lunge. A bent
    # elbow is seen end-on, so the visible sleeve starts further back.
    ts = [
        0,
        0.026,
        0.05,
        0.075,
        0.094,
        0.114,
        0.143,
        0.190,
        b["arm_r_forearm"]["rotate"][-1]["time"],
    ]
    depth = [0, 0, 0.22, 1, 0.86, 0.48, 0, 0, 0]
    b["arm_r_forearm"]["translate"] = channel(
        ts, [(-10 * k, 7 * k) for k in depth], "translate"
    )


def guard_hand(b, channel):
    # In guard the pommel must sit below the central bodice star.
    # Keep the held knife and the ruffle on the very same wrist path.
    keys = b["hand_r"]["translate"]
    # Match the shared guard key used both at rest and between attacks.
    rest = [abs(row["x"] - 14.37) < 0.001 for row in keys]
    values = [
        (row["x"] - 12 * at_rest, row["y"] + 12 * at_rest)
        for row, at_rest in zip(keys, rest)
    ]
    b["hand_r"]["translate"] = b["turn4_hem_r"]["translate"] = channel(
        [k["time"] for k in keys], values, "translate"
    )


def drape(rig):
    """Seat the scalloped folds on the load-bearing thigh without moving the belt."""
    import math

    from attack_expression import grid

    slot = "pelvis_skirt_ruffle"
    art = rig["skins"][0]["attachments"][slot]
    src = art[slot]
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    hull, tri, uv = grid(20, 10)
    # In guard, the forward thigh origin sits in skirt space at (10.8, -44).
    # Bind each point to that pose. Only the fold over the stepping leg drops
    # as it opens. Other attachments and the original slot stay unchanged.
    angle = math.radians(-46.25)
    leg = complex(-66, -39)
    rest = (10.8 - 44j) + leg * complex(math.cos(angle), math.sin(angle))
    vertices = []
    for u, v in uv:
        # Windward side stays high enough for the gold star on the other leg.
        span = max(0.0, 1 - ((u - 0.407) / 0.38) ** 2) ** 2
        gather = 2.8 * math.sin(3 * math.pi * u) * math.sin(math.pi * v)
        x = src["x"] + (u - 0.5) * src["width"] + gather
        y = 38.5 - 89 * v - 31 * span * v
        # The upper edge fits under the belt. Keep the scallops wide
        # at the hem and preserve the bend over the thigh.
        x *= 1 - 0.52 * (1 - v) ** 2
        x += 8 * (1 - v) ** 2
        y -= 5 * (1 - v) ** 2
        base = complex(x, y)
        weight = 0.56 * span * (0.18 + 0.82 * v)
        fold = (base - weight * rest) / (1 - weight)
        links = [("skirt_ruffles", fold, 1 - weight), ("leg_l_thigh", leg, weight)]
        active = [(ids[n], p, w) for n, p, w in links if w > 0.000001]
        vertices.append(len(active))
        for bone, point, factor in active:
            vertices.extend(
                (bone, round(point.real, 5), round(point.imag, 5), round(factor, 6))
            )
    art["turn9_frill"] = {
        "type": "mesh",
        "path": slot,
        "width": src["width"],
        "height": src["height"],
        "vertices": vertices,
        "hull": hull,
        "uvs": [c for p in uv for c in p],
        "triangles": tri,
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
    TORSO: "turn11_guard",
    BELT: "turn11_guard_belt",
    "leg_l_thigh": "turn9_lead",
    "leg_r_thigh": "turn9_support",
    "pelvis_skirt_ruffle": "turn9_frill",
    "leg_l_shin_sock": "turn9_sock_l",
    "leg_r_shin_sock": "turn9_sock_r",
    "arm_r_upper": "turn11_guard_r",
    "arm_l_upper": "turn10_stretch_l",
    "arm_r_forearm_sleeve": "turn9_cuff_r",
    "arm_l_forearm_sleeve": "turn9_trail_l",
}


def leg(rig, side):
    """Continuous weighted knee. The two bone offsets form the tangents
    of a quadratic curve, with the knee joint as their shared control point.
    Uniform longitudinal pacing, smooth anatomical taper and centerline
    alignment prevent upper-thigh swelling and knee-to-shin kinks across
    all twenty-one poses using these legs.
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
    # Normalized V, longitudinal offset relative to the knee, half strip,
    # UV centre, UV radius, painted centerline axis_u and transverse bias.
    if front:
        D = 47.0
        rows = [
            (0, -length - 32.0, 48.0, 0.50, 0.50, 0.495, 0.0),
            (0.112, -length + 34.0, 47.5, 0.50, 0.50, 0.495, 0.0),
            (0.145, -length + 51.0, 46.8, 0.50, 0.49, 0.495, 0.0),
            (0.175, -length + 68.0, 46.8, 0.50, 0.47, 0.495, 0.0),
            (0.213, -length + 88.5, 47.2, 0.50, 0.41, 0.496, 0.0),
            (0.28, -D, 48.4, 0.50, 0.35, 0.498, -0.4),
        ]
        centres = (0.51, 0.51, 0.51, 0.51, 0.51, 0.50, 0.488)
        axes = (0.500, 0.503, 0.506, 0.507, 0.498, 0.482, 0.466)
        shifts = (-0.6, -0.9, -1.1, -1.3, -1.7, -2.3, -2.9)
        for q in range(1, 8):
            t = q / 8
            rows.append(
                (
                    0.28 + 0.19 * t,
                    D * (2 * t - 1),
                    48.4 + 4.8 * math.sin(math.pi * t),
                    centres[q - 1],
                    0.255,
                    axes[q - 1],
                    shifts[q - 1],
                )
            )
        rows += [
            (0.47, D, 48.2, 0.46, 0.34, 0.452, -3.4),
            (0.54, calf * 0.42, 45.5, 0.44, 0.36, 0.438, -3.8),
            (0.60, calf * 0.51, 46.0, 0.45, 0.38, 0.438, -3.8),
            (0.65, calf * 0.59, 48.0, 0.45, 0.40, 0.438, -3.8),
        ]
        outside = (0, 1.6, 4.4, 7.2, 9.2, 8.2, 5.6, 2.8, 0)
        inside = (0, -0.25, -0.4, -0.15, 0.45, 0.0, -0.5, -0.4, 0)
        breadth = (1.0, 0.985, 0.965, 0.95, 0.94, 0.945, 0.965, 0.985, 1.0)
    else:
        D = 40.0
        rows = [
            (0, -length - 32.0, 48.0, 0.50, 0.50, 0.500, 0.0),
            (0.112, -length + 72.0, 47.2, 0.50, 0.50, 0.500, 0.0),
            (0.145, -length + 87.0, 46.5, 0.50, 0.49, 0.501, 0.0),
            (0.175, -length + 98.5, 46.6, 0.50, 0.47, 0.502, 0.0),
            (0.213, -length + 109.0, 47.0, 0.50, 0.41, 0.502, 0.0),
            (0.28, -D, 48.2, 0.50, 0.35, 0.504, -0.4),
        ]
        axes = (0.506, 0.509, 0.515, 0.517, 0.506, 0.488, 0.470)
        shifts = (-0.5, -0.7, -0.9, -1.1, -1.5, -2.0, -2.6)
        for q in range(1, 8):
            t = q / 8
            rows.append(
                (
                    0.28 + 0.19 * t,
                    D * (2 * t - 1),
                    48.2 + 4.2 * math.sin(math.pi * t),
                    0.51,
                    0.255,
                    axes[q - 1],
                    shifts[q - 1],
                )
            )
        rows += [
            (0.47, D, 48.0, 0.46, 0.34, 0.456, -3.2),
            (0.54, calf * 0.35, 45.5, 0.44, 0.36, 0.442, -3.8),
            (0.60, calf * 0.46, 46.0, 0.45, 0.38, 0.442, -3.8),
            (0.65, calf * 0.56, 48.0, 0.45, 0.40, 0.442, -3.8),
        ]
        outside = (0, 0.8, 2.2, 3.6, 4.6, 4.1, 2.8, 1.4, 0)
        inside = (0, -0.15, -0.25, -0.1, 0.25, 0.0, -0.3, -0.25, 0)
        breadth = (1.0, 0.99, 0.975, 0.96, 0.955, 0.96, 0.975, 0.99, 1.0)
    # Opposite offsets of the two joint-local pivots cancel in extension.
    # During flexion the divergence of the bone axes supports the patella
    # and separates the front ridge from the inner fold on both legs.
    hull, tri, grid_uv = grid(8, len(rows) - 1)
    uv = []
    verts = []
    for a, b in grid_uv:
        v, x, r, centre, radius, axis_u, y_shift = rows[round(b * (len(rows) - 1))]
        u = centre + (2 * a - 1) * radius
        uv.extend((round(u, 6), round(v, 6)))
        y = (u - axis_u) * 2 * r + y_shift
        t = max(0, min(1, (x + D) / (2 * D)))
        # Both local vectors live along the axis of their respective bone.
        up = length + (x if x < -D else -D * (1 - t))
        down = x if x > D else D * t
        if 0 < t < 1:
            rail = round(t * 8)
            # Shape from the crease toward the patella.
            blend = min(1, max(0, (u - 0.30) / 0.40))
            y *= breadth[rail]
            ridge = inside[rail] + (outside[rail] - inside[rail]) * blend
            up += ridge / (1 - t)
            down -= ridge / t
        load = (
            0.34
            * min(1, max(0, (-x - D) / 40))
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
    continuous(rig)
    upper_arms(rig, rotation)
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
    drape(rig)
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
        guard_hand(b, channel)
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
        keyframes(TORSO, body, "turn11_")
        keyframes(BELT, [(t, art + "_belt") for t, art in body], "turn11_")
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
        keyframes("arm_r_upper", [(t, art + "_r") for t, art in body], "turn11_")
        if i == 2:
            follow_through(b, channel)
        elif i == 5:
            draw_elbow(b, channel)
        if i in (2, 4):
            keyframes("arm_l_upper", ((a, "brace_l"), (z, "stretch_l")))
        keyframes("arm_r_forearm_sleeve", ((a, "trail_r"), (z, "cuff_r")), "turn9_")
        if i in (1, 2, 4):
            keyframes(
                "arm_l_forearm_sleeve", ((0.056, "cuff_l"), (z, "trail_l")), "turn9_"
            )

    from attack_lunge import lunge
    from attack_plant import plant
    from attack_rise import rise
    from attack_sock import sock
    from attack_spring import spring
    from attack_stream import stream
    from attack_stride import stride
    from attack_wake import wake

    plant(rig, channel, signal)
    lunge(rig, channel, signal)
    stride(rig, channel)
    wake(rig, channel, signal)
    rise(rig, channel)
    sock(rig)
    stream(rig)
    spring(rig, channel, signal)

    from attack_guard import barrier, guard

    guard(rig, channel, signal)
    barrier(rig, channel)
