"""A single bent front leg for Predator. Reuse the painted knee without touching Skewer."""

from math import cos, radians, sin

# Each cross-section preserves a feature of the original painting: the
# underside, vastus highlight, crease and patella, then the calf under the sock.
# Material pixels: inside/outside. Rest cage: knee-relative, Y up. Last
# parameter is the shin's share of the cross-section.
_ROUGH = (
    (0, 699, 0, 97, -171, -12, -164, 62, 0),
    (102, 696, 145, 109, -145, -19, -138, 60, 0),
    (220, 684, 295, 125, -119, -24, -110, 57, 0),
    (328, 662, 456, 145, -94, -23, -81, 52, 0),
    (431, 642, 594, 172, -70, -21, -55, 47, 0),
    (513, 632, 705, 197, -50, -19, -32, 42, 0),
    (574, 629, 795, 222, -36, -18, -14, 38, 0.005),
    (612, 632, 866, 254, -30, -18, 1, 35, 0.04),
    (634, 642, 924, 292, -27, -19, 12, 31, 0.11),
    (642, 651, 970, 338, -25, -20, 19, 25, 0.21),
    (645, 664, 1005, 389, -24, -22, 23, 18, 0.34),
    (645, 679, 1024, 450, -23, -24, 25, 9, 0.50),
    (640, 713, 1024, 531, -22, -29, 26, 0, 0.66),
    (631, 758, 1000, 605, -21, -35, 27, -11, 0.82),
    (621, 820, 1003, 699, -19, -43, 29, -25, 0.94),
    (609, 910, 1001, 813, -17, -53, 31, -39, 1),
    (607, 1008, 993, 959, -14, -65, 33, -58, 1),
    (624, 1110, 977, 1110, -9, -78, 32, -78, 1),
    (664, 1252, 961, 1252, -6, -95, 29, -95, 1),
)


def stride(rig, channel):
    """Add the pose-specific layer after the plant and lunge passes."""
    from attack_expression import grid

    clip = rig["animations"]["card_heavy_predator"]
    slot, shin = "leg_l_thigh", "leg_l_shin"
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    mesh = rig["skins"][0]["attachments"][slot]
    length = rig["bones"][ids[slot]]["length"]
    upper = complex(cos(radians(-6.6)), sin(radians(-6.6)))
    lower = complex(cos(radians(-80)), sin(radians(-80)))
    hull, triangles, coords = grid(10, len(_ROUGH) - 1)
    tex, vertices = [], []
    for u, v in coords:
        xi, yi, xo, yo, x, y, X, Y, share = _ROUGH[round(v * (len(_ROUGH) - 1))]
        tex.extend(
            (
                round((xi + u * (xo - xi)) / 1254, 7),
                round((yi + u * (yo - yi)) / 1254, 7),
            )
        )
        p = complex(x + (X - x) * u, y + (Y - y) * u)
        links = [(slot, length + p / upper, 1 - share), (shin, p / lower, share)]
        vertices.append(sum(w > 0 for _, _, w in links))
        for name, local, w in links:
            if w > 0:
                vertices.extend(
                    (ids[name], round(local.real, 5), round(local.imag, 5), round(w, 6))
                )
    mesh["turn13_lunge"] = {
        "type": "mesh",
        "path": "turn10_lunge",
        "width": 210,
        "height": 222,
        "vertices": vertices,
        "triangles": triangles,
        "uvs": tex,
        "hull": hull,
    }
    for frame in clip["slots"][slot]["attachment"]:
        if frame["name"] == "turn10_lunge":
            frame["name"] = "turn13_lunge"
    ts = [0, 0.098, 0.124, 0.146, 0.169, 0.187, 0.215, 0.244, 0.274, 0.30, 0.34, 0.96]
    step = [0, 0, 0.08, 0.43, 0.90, 1, 1, 0.65, 0.22, 0, 0, 0]
    clip["bones"][slot] = {
        "translate": channel(ts, [(-26 * z, -5.4 * z) for z in step], "translate")
    }
