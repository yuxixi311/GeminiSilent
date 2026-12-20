"""Bake the two-hand Backflip pickup using the combat rig and existing hand art."""

import cmath
import math
from copy import deepcopy

_LENGTH = 0.96
# The pelvis turns through the handstand; the second knee folds later.
# t, root x / y, roll, pelvis, lower spine, upper spine, neck, gaze
_FLIGHT = [
    (0, 0, -20, 0, -1.2, -1.2, -1.4, 0.8, 1.6),
    (0.044, 9, -49, 0, -4, -5, -6, 2, 5),
    (0.098, 19, -117, 0, -6, -8, -13, 5, 11),
    (0.126, 11, -100, 0, -3, -6, -6, 6, 11),
    (0.150, 3, -53, 0, -2, 1, 2, 4, 7),
    (0.165, 1, -26, 0, 0, 3, 4, 3, 5),
    (0.170, -1, -16, 0, 0, 4, 5, 4, 6),
    (0.204, -22, 82, 13, 4, 7, 9, 3, 3),
    (0.248, -48, 189, 45, 4, 6, 7, -2, -4),
    (0.300, -71, 277, 96, 1, -3, -4, -4, -5),
    (0.352, -86, 331, 146, -4, -8, -8, -3, -6),
    (0.392, -96, 347, 184, -7, -7, -8, -3, -3),
    (0.449, -102, 327, 237, -6, -8, -6, 0, 2),
    (0.502, -95, 266, 290, -3, -5, -3, 4, 4),
    (0.553, -74, 172, 334, 1, 2, 2, 4, 5),
    (0.595, -49, 64, 355, 1, 3, 2, 2, 2),
    (0.625, -31, -25, 360, 1, 0, -4, 3, 6),
    (0.630, -29, -38, 360, 1, -2, -6, 3, 8),
    (0.685, -32, -115, 360, -7, -10, -12, 5, 10),
    (0.716, -29, -103, 360, -6, -9, -11, 5, 9),
    (0.806, -10, -36, 360, -1, -2, -3, 3, 5),
    (0.877, 1, -17, 360, 1, 1, 0, 0, -2),
    (_LENGTH, 0, -20, 360, -1.2, -1.2, -1.4, 0.8, 1.6),
]

# t, upper angle, absolute forearm angle in chest space, hand offset,
# shoulder x/y, local extension. A reverse palm opens toward the gold star.
_R = [
    (0, 38, 69, -29, -3, -30, 0),
    (0.10, 9, 53, -28, -17, -29, 0.6),
    (0.159, 12, -6, -13, -15, -22, 0.85),
    (0.230, -6, -56, -21, -13, -20, 1),
    (0.308, 17, -89, -32, -18, -24, 1),
    (0.386, 23, -103, -46, -22, -24, 1),
    (0.433, 34, -89, -33, -15, -25, 0.85),
    (0.519, 27, -76, -30, -16, -26, 0.81),
    (0.582, 22, -52, -33, -14, -28, 0.96),
    (0.65, 20, -32, -18, -10, -30, 0.94),
    (0.694, 27, -28, -18, -11, -32, 0.89),
    (0.75, 29, -8, -22, -9, -30, 0.67),
    (0.813, 21, 34, -28, -12, -31, 0.55),
    (0.89, 34, 66, -28, -5, -31, 0.1),
    (_LENGTH, 38, 69, -29, -3, -30, 0),
]
_L = [
    (0, -11, 28, -7, -2, 9),
    (0.09, -23, 6, -4, -9, 5),
    (0.157, 17, 54, -16, 10, 10),
    (0.219, 31, 68, -18, 12, 13),
    (0.31, 43, 59, -25, 12, 10),
    (0.384, 51, 62, -26, 15, 12),
    (0.452, 48, 54, -20, 15, 9),
    (0.497, 35, 44, -15, 15, 10),
    (0.559, 30, 29, -9, 13, 11),
    (0.626, 14, 27, -12, 10, 10),
    (0.683, 11, 26, -18, 10, 10),
    (0.745, 25, 41, -12, 13, 11),
    (0.819, 1, 30, -12, 2, 9),
    (0.882, -15, 24, -9, -3, 8),
    (_LENGTH, -11, 28, -7, -2, 9),
]


def flip(rig, channel, signal):
    from attack_views import anchor_arms, support

    films = rig["animations"]
    clip = films["card_backflip_star"]
    entry = films["card_defend"]
    b = clip["bones"]
    slots = clip["slots"]

    def key(name, track, *rows):
        b.setdefault(name, {})[track] = channel(
            [t for t, _ in rows], [v for _, v in rows], track
        )

    def show(name, *rows):
        slots[name] = {"attachment": [{"time": t, "name": v} for t, v in rows]}

    def rgba(name, *rows):
        slots[name]["rgba"] = [{"time": t, "color": v} for t, v in rows]

    # The old sleeve and sock deforms were made for the retired attachments.
    # Keep the timed IK/transform mix and the two original guard events.
    clip.pop("attachments", None)
    clip["drawOrder"] = deepcopy(entry["drawOrder"])
    for name, layer in entry["slots"].items():
        if not name.startswith("vfx_") and name != "potion_flask_nebula":
            slots[name] = {kind: [deepcopy(track[0])] for kind, track in layer.items()}
    show("flip_skull", (0, None))
    for name, tracks in entry["bones"].items():
        for kind, ch in tracks.items():
            if name.startswith("vfx_") or kind in b.get(name, {}):
                continue
            first = signal(0, ch, kind)
            val = first[0] if kind == "rotate" else first
            key(name, kind, (0, val), (_LENGTH, val))
    for slot, art in [
        ("arm_r_upper", "turn9_elbow_r"),
        ("torso_chest_bodice", "turn9_ready"),
        ("torso_waist_belt", "turn9_midriff"),
        ("arm_r_forearm_sleeve", "turn9_trail_r"),
        ("arm_l_forearm_sleeve", "turn9_cuff_l"),
    ]:
        guard = slots[slot]["attachment"][0]["name"]
        show(slot, (0, guard), (0.054, art), (0.854, guard))
    show(
        "head_face_base",
        (0, "turn5_focus_a"),
        (0.048, "turn6_link_a"),
        (0.089, "turn5_focus_b"),
        (0.239, "turn6_link_b"),
        (0.296, "turn5_focus_c"),
        (0.366, "turn6_link_b"),
        (0.43, "turn5_focus_b"),
        (0.608, "turn6_link_a"),
        (0.668, "turn8_half"),
        (0.708, "turn6_link_a"),
        (0.755, "turn5_focus_b"),
        (0.832, "turn6_link_a"),
        (0.9, "turn5_focus_a"),
    )
    key("body_root", "translate", *((q[0], q[1:3]) for q in _FLIGHT))
    for j, bone in enumerate(
        ("body_root", "hip", "spine_lower", "chest", "neck", "head"), 3
    ):
        key(bone, "rotate", *((q[0], q[j]) for q in _FLIGHT))
    key(
        "spine_lower",
        "translate",
        (0, (0, 0)),
        (0.095, (1, -12)),
        (0.19, (0, -1)),
        (0.39, (1, -15)),
        (0.56, (0, 0)),
        (0.691, (0, -13)),
        (0.9, (0, 0)),
        (_LENGTH, (0, 0)),
    )
    key(
        "chest",
        "scale",
        (0, (0.994, 0.988)),
        (0.094, (1.01, 0.96)),
        (0.22, (1, 1)),
        (0.38, (1.01, 0.976)),
        (0.57, (1, 1)),
        (0.68, (1.01, 0.97)),
        (_LENGTH, (0.994, 0.988)),
    )
    for side, arcs in (("r", _R), ("l", _L)):
        k = "arm_" + side
        key(k + "_upper", "rotate", *((q[0], q[1]) for q in arcs))
        key(k + "_upper", "translate", *((q[0], q[4:6]) for q in arcs))
        key(k + "_forearm", "rotate", *((q[0], q[2] - q[1]) for q in arcs))
        key("hand_" + side, "rotate", *((q[0], q[3]) for q in arcs))
        first, end = (0.128, 0.813) if side == "r" else (0.116, 0.81)
        for name in ("hand_" + side + "_fingers_front", "dagger_" + side):
            grip = slots[name]["attachment"][0]["name"]
            show(name, (0, grip), (first, None), (end, grip))
        show(
            "hand_" + side + "_swap",
            (0, None),
            (first, "flip_hand_" + side + "_swap"),
            (end, None),
        )
        key(
            "dagger_" + side,
            "scale",
            (0, (1, 1)),
            (first - 0.045, (1, 1)),
            (first, (0.93, 0.93)),
            (end, (0.93, 0.93)),
            (end + 0.076, (1, 1)),
            (_LENGTH, (1, 1)),
        )
        rgba(
            "dagger_" + side,
            (0, "ffffffff"),
            (first - 0.049, "ffffffff"),
            (first, "ffffff00"),
            (end, "ffffff00"),
            (end + 0.055, "ffffffff"),
            (_LENGTH, "ffffffff"),
        )
    key(
        "ribbon_l_1",
        "rotate",
        (0, 2.195),
        (0.122, 3.64),
        (0.198, -6.76),
        (0.277, -11.44),
        (0.376, -6.76),
        (0.463, -3.64),
        (0.547, -8.32),
        (0.64, -12),
        (0.69, -18),
        (0.783, -3),
        (0.854, -3.64),
        (0.913, 1.56),
        (_LENGTH, 2.195),
    )
    key(
        "hand_r",
        "translate",
        *((v[0], (2.37 + 35.8 * v[6], -5.96 - 38.74 * v[6])) for v in _R),
    )
    b["turn4_hem_r"] = deepcopy({"translate": b["hand_r"]["translate"]})
    key(
        "turn4_hem_l",
        "translate",
        (0, (0, 0)),
        (0.118, (6, 4)),
        (0.51, (6, 4)),
        (0.79, (8, 6)),
        (0.843, (9, 5)),
        (0.89, (0, 0)),
        (_LENGTH, (0, 0)),
    )
    anchor_arms(b, _LENGTH, channel, signal, 0)
    for side in "lr":
        key("ik_foot_" + side, "translate", (0, (0.0, 0.0)), (_LENGTH, (0.0, 0.0)))
    support(b, _LENGTH, channel, signal)
    # t, left femur / shin / toe, right femur / shin / toe.
    for j, side in enumerate(("l", "r")):
        for k, part in enumerate(("thigh", "shin", "foot")):
            bone = "leg_" + side + "_" + part
            saved = b[bone]["rotate"]
            series = [
                (fr["time"], round(fr["value"], 4)) for fr in saved if fr["time"] < 0.17
            ]
            series.extend(
                (row[0], row[1 + j * 3 + k])
                for row in (
                    (0.170, 12.436, -22.699, 10.263, 10.492, -19.997, 9.505),
                    (0.211, 11, -8, -10, 4, -11, -14),
                    (0.267, 48, -38, -11, 15, -22, -18),
                    (0.329, 85, -71, -12, 38, -55, -14),
                    (0.389, 87, -87, -16, 59, -72, -13),
                    (0.453, 63, -71, -20, 69, -84, -10),
                    (0.514, 26, -36, -16, 57, -67, -8),
                    (0.569, 10, -16, -8, 31, -39, -12),
                    (0.603, 16, -16, 0, 18, -27, -5),
                    (0.625, 16.453, -21.282, 3.829, 20.815, -31.767, 9.952),
                )
            )
            series.extend(
                (fr["time"], round(fr["value"], 4))
                for fr in saved
                if fr["time"] > 0.625
            )
            key(bone, "rotate", *series)
    _catch(rig, clip, key, show, rgba, signal)


def _catch(rig, clip, key, show, rgba, signal):
    bones = {bone["name"]: bone for bone in rig["bones"]}
    tracks = clip["bones"]

    def frame(t, n):
        bone = bones[n]
        if "parent" not in bone:
            return (0j, 1 + 0j, 1j)
        p, u, v = frame(t, bone["parent"])

        def animated(k, default):
            ch = tracks.get(n, {}).get(k)
            return signal(t, ch, k) if ch else default

        x, y = animated("translate", (0, 0))
        a = math.radians(animated("rotate", (0,))[0] + bone.get("rotation", 0))
        sx, sy = animated("scale", (1, 1))
        return (
            p + (x + bone.get("x", 0)) * u + (y + bone.get("y", 0)) * v,
            (u * math.cos(a) + v * math.sin(a)) * sx,
            (v * math.cos(a) - u * math.sin(a)) * sy,
        )

    def grip(t, side):
        p, u, v = frame(t, "hand_" + side)
        return p + u * (40 if side == "r" else 31) - v * (9 if side == "r" else 14)

    def aim(name, points):
        origin = complex(bones[name]["x"], bones[name]["y"])
        key(
            name,
            "translate",
            *((t, ((z - origin).real, (z - origin).imag)) for t, z in points),
        )

    # While airborne, the legs use FK. If a new card interrupts the roll,
    # an elevated target lets IK resume without forcing the knees through the hip.
    for h in "lr":

        def target(t, h=h):
            p, _, _ = frame(t, "leg_" + h + "_foot")
            return p

        bone = "ik_foot_" + h
        desc = bones[bone]
        ground = complex(desc["x"], desc["y"])
        tilt = (
            [(0.3, 0, 700), (0.432, 0, 700), (0.495, -211, 590)]
            if h == "l"
            else [(0.3, -100, 600), (0.432, -100, 600), (0.495, -270, 690)]
        )
        aim(
            bone,
            [
                (0, ground),
                (0.165, ground),
                (0.17, target(0.17)),
                (0.219, target(0.219)),
                (0.26, target(0.26)),
            ]
            + [(ts, complex(v, w)) for ts, v, w in tilt]
            + [
                (0.57, target(0.57)),
                (0.625, target(0.625)),
                (0.63, ground),
                (0.96, ground),
            ],
        )
    # Both cards and partners are rooted in the stage. Solve the two catch
    # points after the arm controls so that an upside-down palm stays attached.
    near = grip(0.386, "r")
    far = grip(0.497, "l")
    aim(
        "star_orb_left",
        [
            (0, -321.651 + 694.088j),
            (0.085, -365 + 604j),
            (0.186, -332 + 417j),
            (0.295, -124 + 329j),
            (0.346, 86 + 420j),
            (0.386, near),
            (0.418, 225 + 793j),
            (0.479, 65 + 1041j),
            (0.554, -262 + 874j),
            (0.664, -331 + 589j),
            (0.746, -294 + 524j),
            (0.859, -337 + 675j),
            (0.96, -321.651 + 694.088j),
        ],
    )
    aim(
        "star_orb_right",
        [
            (0, 282.956 + 785.182j),
            (0.139, 374 + 649j),
            (0.256, 407 + 474j),
            (0.381, 386 + 344j),
            (0.455, 240 + 322j),
            (0.497, far),
            (0.542, 287 + 511j),
            (0.613, 358 + 571j),
            (0.702, 362 + 437j),
            (0.784, 389 + 588j),
            (0.899, 298 + 766j),
            (0.96, 282.956 + 785.182j),
        ],
    )
    for i, (orb, side, take, finish, hue, angle) in enumerate(
        [
            ("star_orb_left", "r", 0.386, 0.805, "fff4d6", 25),
            ("star_orb_right", "l", 0.497, 0.805, "d0efff", -24),
        ]
    ):
        key(
            orb,
            "scale",
            (0, (1, 1)),
            (0.165, (0.88, 0.88)),
            (take - 0.03, (1.12, 1.12)),
            (take, (0.68, 0.68)),
            (take + 0.046, (0.48, 0.48)),
            (0.694, (0.54, 0.54)),
            (0.96, (1, 1)),
        )
        name = "vfx_card_0" + str(i + 1)
        show(
            name, (0, None), (take - 0.015, "vfx2_star_card_blue_gold"), (finish, None)
        )
        rgba(
            name,
            (take - 0.015, hue + "00"),
            (take, hue + "ba"),
            (take + 0.026, hue + "ff"),
            (0.717, hue + "ff"),
            (0.77, hue + "ba"),
            (finish - 0.001, hue + "00"),
        )
        key(
            name,
            "scale",
            (take - 0.015, (0.03, 0.03)),
            (take, (0.3, 0.3)),
            (take + 0.046, (0.78, 0.78)),
            (0.644, (0.84, 0.84)),
            (0.719, (0.77, 0.77)),
            (0.774, (0.31, 0.31)),
            (finish, (0.04, 0.04)),
        )
        key(
            name,
            "rotate",
            (take - 0.015, -angle),
            (take + 0.049, -angle * 0.56),
            (0.591, angle * 1.16),
            (0.682, angle),
            (0.744, angle * 0.52),
            (finish, 0),
        )
        sample = sorted(
            set(
                [take - 0.015, take, finish]
                + [j / 1000 for j in range(round(1000 * take) + 12, 805, 12)]
            )
        )

        def held(t, take=take, finish=finish, i=i, side=side):
            w = min(1, max(0, (t - take) / 0.042)) * min(1, max(0, (finish - t) / 0.09))
            if not i:
                off = (
                    cmath.exp(
                        1j * math.radians(min(155.0, max(12.0, 12 + (t - take) * 920)))
                    )
                    * 57
                )
            else:
                off = (
                    cmath.exp(1j * math.radians(min(24.0, -28 + (t - take) * 386))) * 61
                )
            return grip(t, side) + w * off

        aim(name, [(t, held(t)) for t in sample])
    show("vfx_star_burst", (0, None), (0.688, "vfx_star_burst_4pt"), (0.8, None))
    rgba(
        "vfx_star_burst", (0.688, "ffffff00"), (0.727, "ffffffb8"), (0.798, "ffffff00")
    )
    aim(
        "vfx_star_burst",
        [(t, grip(t, "l") + 35 + 2j) for t in [0.688, 0.707, 0.735, 0.765, 0.8]],
    )
    key(
        "vfx_star_burst",
        "scale",
        (0.688, (0.09, 0.09)),
        (0.73, (0.42, 0.42)),
        (0.8, (0.03, 0.03)),
    )
    key(
        "vfx_shield_wall",
        "translate",
        (0.144, (358, -318)),
        (0.204, (378, -274)),
        (0.276, (379, -282)),
        (0.385, (365, -316)),
        (0.526, (351, -303)),
    )
    key(
        "vfx_shield_wall",
        "scale",
        (0.144, (0.06, 0.06)),
        (0.204, (0.46, 0.58)),
        (0.276, (0.47, 0.54)),
        (0.385, (0.34, 0.34)),
        (0.526, (0.03, 0.03)),
    )
    rgba(
        "vfx_shield_wall",
        (0.144, "ffffff00"),
        (0.206, "fff3d881"),
        (0.274, "fff3d86c"),
        (0.357, "fff3d800"),
    )
