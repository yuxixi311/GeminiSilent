"""Articulated perspective views for the three attack cards and shared guard."""

import math

from attack_expression import CLIPS

# Each angle has a distinct painted arm opening and seam. Seat the hem
# against the belt and rotate back into local chest space before binding.
VIEWS = {
    "ready": (4 + 28j, 125, 136, 0),
    "open": (4 + 26j, 116, 139, 0),
    "bank": (2 + 27j, 126, 134, 12),
    "pierce": (2 + 21j, 138, 136, 17),
}
TORSO = "torso_chest_bodice"
REST = {
    TORSO: "turn9_ready",
    "torso_waist_belt": "turn9_midriff",
    "leg_l_thigh": "turn9_lead",
    "leg_r_thigh": "turn9_support",
    "pelvis_skirt_ruffle": "turn9_frill",
    "leg_l_shin_sock": "turn9_sock_l",
    "leg_r_shin_sock": "turn9_sock_r",
    "arm_r_upper": "turn9_elbow_r",
    "arm_l_upper": "turn9_reach_l",
    "arm_r_forearm_sleeve": "turn9_cuff_r",
    "arm_l_forearm_sleeve": "turn9_trail_l",
}


def leg(rig, side):
    """Continuous weighted knee. The two bone offsets form the tangents
    of a quadratic curve, with the knee joint as their shared control point.
    Restrict the inside UV rail to keep it clear at a full lunge.
    """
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
                0.51,
                0.245,
            )
        )
    rows += [
        (0.47, D, 51, 0.46, 0.34),
        (0.54, calf * 0.42, 46, 0.44, 0.36),
        (0.60, calf * 0.51, 46, 0.45, 0.38),
        (0.65, calf * 0.59, 48, 0.45, 0.4),
    ]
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


def seat_garment(p, u, v, name):
    # Narrow armholes around the shoulder socket in each view. A slightly
    # deeper front hem meets the belt even when the shoulders are opposed.
    p -= 5j * math.sin(math.pi * v) ** 0.8
    centres = {
        "ready": (-37 + 28j,),
        "bank": (-31 + 20j,),
        "pierce": (-25 + 14j,),
        "open": (-47 + 28j, 46 + 28j),
    }
    for hole in centres[name]:
        target = (-39 + 31j) if hole.real < 0 else (36 + 26j)
        delta = p - hole
        w = max(0, 1 - (abs(delta) / 67) ** 2) ** 1.55
        p += w * (target - hole - 0.37 * delta)
    if name == "open":
        p -= 10 * u**3 * math.sin(math.pi * min(1, v * 1.5))
    if name in ("pierce", "bank"):
        p += (16 + 9j) * ((1 - u) * v) ** 3
    return p


def midriff(rig):
    """Bridge the cropped hem to the low V belt, not to the rotating shoulder.
    The upper rail follows the ribcage, the bottom one follows the hips.
    """
    from attack_expression import grid

    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    hull, tri, uv = grid(10, 10)
    verts = []
    for u, v in uv:
        x = (u - 0.5) * 117
        t = v * v * (3 - 2 * v)
        top = complex(x * (0.83 + 0.17 * v) + 1, -22 - 89 * v)
        bottom = complex(x - 7, 156 - 110 * v + 5 * u * v - (23 + 11 * u) * v**7)
        # Chest and hip coordinates are local to their own bones.
        verts.extend(
            (
                2,
                ids["chest"],
                round(top.real, 4),
                round(top.imag, 4),
                round(1 - t, 6),
                ids["hip"],
                round(bottom.real, 4),
                round(bottom.imag, 4),
                round(t, 6),
            )
        )
    rig["skins"][0]["attachments"]["torso_waist_belt"]["turn9_midriff"] = {
        "type": "mesh",
        "path": "turn9_midriff",
        "width": 117,
        "height": 119,
        "vertices": verts,
        "uvs": [t for pair in uv for t in pair],
        "triangles": tri,
        "hull": hull,
    }


def bind(rig, mesh, rotation):
    midriff(rig)
    folds = rig["skins"][0]["attachments"]["pelvis_skirt_ruffle"]
    folds["turn9_frill"] = {
        **folds["pelvis_skirt_ruffle"],
        "path": "pelvis_skirt_ruffle",
        "height": 89,
        "y": -6,
    }
    for name, (centre, w, h, roll) in VIEWS.items():
        mesh(
            TORSO,
            name,
            "chest",
            centre,
            w,
            h,
            roll,
            [
                ("turn4_ribs", lambda u, v: 0.45 * math.sin(math.pi * v) ** 2),
                ("turn4_seam", lambda u, v: 0.96 * v**4),
                (
                    "turn4_clavicle_r",
                    lambda u, v: (
                        0.84 * (1 - u) ** 2 * math.sin(math.pi * min(1, v * 1.5)) ** 2
                    ),
                ),
                (
                    "turn4_clavicle_l",
                    lambda u, v: 0.84 * u**2 * math.sin(math.pi * min(1, v * 1.5)) ** 2,
                ),
            ],
            project=lambda p, u, v, name=name: seat_garment(p, u, v, name),
        )

    for side in "rl":
        near = side == "r"

        def cap(p, u, v, near=near):
            a = max(0, 1 - ((p.real - 20) / 40) ** 2)
            return p + complex(a * (6 if near else 9), -p.imag * a * 0.13)

        for name, roll, w, h in (("reach", 10, 103, 56), ("elbow", 38, 92, 85)):
            mesh(
                "arm_" + side + "_upper",
                name,
                "turn4_socket_" + side,
                25 + 0j if near else 23 + 0j,
                w * 0.98 if near else w * 0.84,
                h * 0.92 if near else h * 0.85,
                roll,
                [
                    (
                        "turn4_cap_" + side,
                        lambda u, v: (
                            0.53 * math.sin(math.pi * u) * math.sin(math.pi * v)
                        ),
                    )
                ],
                alias=name + "_" + side,
                project=cap,
            )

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

        def keyframes(slot, frames, slots=slots):
            start = REST[slot]
            timeline = slots[slot]["attachment"]
            slots[slot]["attachment"] = (
                [{"time": 0, "name": start}]
                + [{"time": t, "name": "turn9_" + name} for t, name in frames]
                + [timeline[-1]]
            )

        body = (
            ((0.128, "open"), (0.334, "ready")),
            ((0.09, "bank"), (0.14, "pierce"), (0.30, "bank"), (0.45, "ready")),
            ((0.094, "bank"), (0.275, "ready")),
            ((0.038, "open"), (0.266, "ready")),
            ((0.061, "bank"), (0.134, "pierce"), (0.254, "bank"), (0.319, "ready")),
        )[i - 1]
        keyframes(TORSO, body)
        a, z = (
            (0.08, 0.39),
            (0.084, 0.52),
            (0.084, 0.276),
            (0.07, 0.24),
            (0.09, 0.32),
        )[i - 1]
        keyframes("arm_r_upper", ((a, "reach_r"), (z, "elbow_r")))
        keyframes("arm_r_forearm_sleeve", ((a, "trail_r"), (z, "cuff_r")))
        if i in (1, 2, 4):
            keyframes("arm_l_forearm_sleeve", ((0.056, "cuff_l"), (z, "trail_l")))
