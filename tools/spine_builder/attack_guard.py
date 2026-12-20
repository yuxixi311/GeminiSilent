"""Silently bake two active guards. The original card IDs, clock, FX and hooks stay in place."""

from copy import deepcopy

# Time, root travel, absolute pelvis/lumbar/chest/eye angles, trailing cloth cue.
_BRACE = [
    (0.042, -13, -33, 5, 1, 4, 1, 3),
    (0.093, -17, -59, 9, -2, -6, -4, 7),
    (0.140, 6, -72, 6, -7, -13, -8, 1),
    (0.205, 27, -67, -2, -10, -16, -7, -5),
    (0.258, 34, -74, -4, -11, -14, -4, -2),
    (0.292, 15, -97, 2, -7, -17, -9, 7),
    (0.325, -2, -106, 6, -1, -12, -12, 12),
    (0.398, 12, -94, 3, -6, -13, -7, -6),
    (0.487, 22, -80, 1, -9, -12, -4, -4),
    (0.597, 10, -59, 0, -4, -6, -3, 4),
    (0.714, -9, -25, 3, 1, 1, 2, -3),
    (0.810, 1, -22, -2, -2, -5, -3, 1),
]
_SLIP = [
    (0.050, 7, -34, -5, -3, -8, -4, -2),
    (0.108, 23, -50, -10, -4, -10, -7, -4),
    (0.166, 17, -62, -4, -5, -12, -6, 1),
    (0.266, -19, -70, 6, 6, -2, -1, 6),
    (0.384, -49, -87, 12, 8, 3, -4, 8),
    (0.470, -59, -77, 14, 13, 9, 0, 0),
    (0.528, -44, -62, 8, 8, 5, 1, -4),
    (0.552, -27, -53, 2, 4, -2, 2, -7),
    (0.635, 16, -46, -10, 1, -9, 4, -10),
    (0.729, 17, -56, -5, 0, -7, -2, 3),
    (0.885, -5, -34, 3, -4, -4, -4, 4),
    (1.044, 1, -18, -1, -1, -3, 0, -1),
]
# Time, upper arm, forearm in chest space, blade direction in world space.
# The near hand uses a reversed grip. Its blade descends over the ascending far blade.
_NEAR = [
    (0.031, 19, 57, -132, -9, -31),
    (0.060, 8, 62, -74, -19, -31),
    (0.082, 7, 64, -39, -22, -30),
    (0.108, 37, 77, -19, -8, -27),
    (0.140, 60, 78, -16, 6, -25),
    (0.216, 71, 77, -16, 11, -24),
    (0.266, 69, 75, -14, 9, -25),
    (0.298, 60, 81, -19, 0, -28),
    (0.322, 37, 81, -21, -7, -25),
    (0.352, 8, 66, -41, -22, -30),
    (0.394, 13, 55, -107, -15, -31),
    (0.468, 33, 60, -138, -5, -29),
    (0.596, 30, 57, -145, -6, -30),
    (0.714, 32, 63, -137, -4, -29),
    (0.817, 39, 71, -149, -3, -29),
]
_FAR = [
    (0.052, 25, 27, 22, 9, 13),
    (0.086, 25, 22, 32, 14, 10),
    (0.140, -12, -18, 48, 11, 8),
    (0.21, -5, -13, 52, 13, 10),
    (0.256, -6, -12, 51, 12, 11),
    (0.294, -18, -19, 46, 9, 6),
    (0.326, 9, 10, 37, 14, 10),
    (0.355, 25, 28, 31, 16, 7),
    (0.394, 15, 32, 36, 10, 9),
    (0.483, -3, 24, 52, 3, 10),
    (0.597, -6, 31, 51, 1, 8),
    (0.731, -13, 35, 58, -3, 10),
    (0.815, -11, 27, 49, -2, 9),
]
_SWING = [
    (0.050, 20, 56, -127, -10, -32),
    (0.093, 7, 62, -54, -20, -28),
    (0.118, 28, 75, -30, -14, -29),
    (0.167, 64, 78, -18, 7, -25),
    (0.250, 65, 72, -14, 6, -24),
    (0.290, 57, 68, -12, 2, -28),
    (0.321, 14, 61, -20, -19, -29),
    (0.353, 6, 60, -47, -22, -30),
    (0.404, 22, 43, -107, -15, -28),
    (0.524, 39, 38, -122, -10, -26),
    (0.684, 27, 47, -146, -8, -24),
    (0.824, 23, 43, -150, -8, -24),
    (1.017, 42, 74, -139, -1, -29),
]
_LIFT = [
    (0.058, 20, 28, 27, 10, 12),
    (0.105, 25, 25, 31, 16, 7),
    (0.170, -8, -9, 52, 11, 11),
    (0.253, -7, -13, 55, 10, 9),
    (0.285, -8, -10, 50, 9, 6),
    (0.322, 17, 14, 41, 13, 8),
    (0.361, 30, 30, 32, 17, 6),
    (0.459, 25, 42, 28, 12, 8),
    (0.561, 31, 39, 34, 9, 7),
    (0.650, 21, 45, 27, 7, 6),
    (0.765, 8, 38, 38, 3, 8),
    (0.910, -7, 19, 44, -6, 7),
    (1.071, -12, 27, 53, -2, 9),
]


def guard(rig, channel, signal):
    from attack_views import anchor_arms, support

    clips = rig["animations"]
    template = clips["card_light_strike"]
    for key, end, beats, near, far in [
        ("card_defend", 0.88, _BRACE, _NEAR, _FAR),
        ("card_deflect", 1.20, _SLIP, _SWING, _LIFT),
    ]:
        old = clips[key]
        slip = key == "card_deflect"
        bones, slots = {}, {}
        for name, tracks in template["bones"].items():
            bones[name] = {}
            for kind, frame in tracks.items():
                start = signal(0, frame, kind)
                val = start[0] if kind == "rotate" else start
                bones[name][kind] = channel([0, end], [val, val], kind)

        def emit(name, times, values, kind="rotate", *, bones=bones, end=end):
            base = signal(0, bones[name][kind], kind)
            v = base[0] if kind == "rotate" else base
            bones[name][kind] = channel([0, *times, end], [v, *values, v], kind)

        times = [q[0] for q in beats]
        emit("body_root", times, [q[1:3] for q in beats], "translate")
        for j, bone in enumerate(("hip", "spine_lower", "chest"), 3):
            emit(bone, times, [q[j] - (q[j - 1] if j > 3 else 0) for q in beats])
        for bone, weight in [("neck", 0.42), ("head", 0.58)]:
            emit(bone, times, [(q[6] - q[5]) * weight for q in beats])

        def pitch(t, *, bones=bones):
            return sum(
                signal(t, bones[n]["rotate"], "rotate")[0]
                for n in ("hip", "spine_lower", "chest")
            )

        bones["spine_lower"]["translate"] = channel(
            [0, 0.072, 0.136, 0.513, 0.77, end],
            [(0, 0), (1, -9), (2, -19), (2, -19), (1, -4), (0, 0)],
            "translate",
        )
        for side, arcs in (("r", near), ("l", far)):
            ts = [q[0] for q in arcs]
            upper = "arm_" + side + "_upper"
            emit(upper, ts, [q[1] for q in arcs])
            emit(upper, ts, [q[4:6] for q in arcs], "translate")
            emit("arm_" + side + "_forearm", ts, [q[2] - q[1] for q in arcs])
            for bone, weight in (("hand_", 0.55), ("dagger_", 0.45)):
                bias = 159.07696 if side == "r" else -37.32014
                emit(
                    bone + side,
                    ts,
                    [(q[3] + bias - pitch(q[0]) - q[2]) * weight for q in arcs],
                )
        reach = (38.2, -44.7)
        emit("hand_r", [0.075, 0.77 if slip else 0.607], [reach, reach], "translate")
        bones["turn4_hem_r"] = deepcopy({"translate": bones["hand_r"]["translate"]})
        emit(
            "turn4_hem_l",
            [0.092, 0.298, 0.378],
            [(11.0, 8.0), (11.0, 8.0), (0.0, 0.0)],
            "translate",
        )
        anchor_arms(bones, end, channel, signal, 0)
        support(bones, end, channel, signal)
        for chain, strength in [
            (("ear_cat_r", "action_tip_r"), 0.81),
            (("ear_cat_l", "action_tip_l"), -0.73),
            (("hair_back_root", "hair_back_c1", "hair_back_c2", "hair_back_c3"), -0.48),
            (("hair_side_lock_near_1", "hair_side_lock_near_2"), -0.55),
            (("hair_side_lock_far_1", "hair_side_lock_far_2"), -0.47),
            (("coat_l_1", "coat_l_2", "coat_l_3"), -0.68),
            (("coat_r_1", "coat_r_2", "coat_r_3"), -0.74),
            (("ribbon_l_1", "ribbon_l_2", "ribbon_l_3"), -0.63),
            (("ribbon_r_1", "ribbon_r_2", "ribbon_r_3"), -0.51),
            (("tail_1", "tail_2", "tail_3", "tail_4", "tail_5"), -0.57),
            (("skirt_apron", "skirt_ruffles", "potion_flask_hip"), -0.47),
        ]:
            for j, bone in enumerate(chain):
                start = bones[bone]["rotate"][0]["value"]
                ts = [t + 0.012 * (1 + j) for t in times]
                emit(bone, ts, [start + q[-1] * strength for q in beats])
        for name, tracks in template["slots"].items():
            slots[name] = {k: [deepcopy(v[0])] for k, v in tracks.items()}
        for sl, art in [
            ("arm_r_upper", "turn9_elbow_r"),
            ("torso_chest_bodice", "turn9_ready"),
            ("torso_waist_belt", "turn9_midriff"),
            ("arm_l_forearm_sleeve", "turn9_cuff_l"),
        ]:
            ready = slots[sl]["attachment"][0]["name"]
            slots[sl] = {
                "attachment": [
                    {"time": 0, "name": ready},
                    {"time": 0.047, "name": art},
                    {"time": round(end - 0.079, 3), "name": ready},
                ]
            }
        view = [
            (0, "turn5_focus_a"),
            (0.052, "turn6_link_a"),
            (0.09, "turn5_focus_b"),
            (0.32 if slip else 0.217, "turn6_link_b"),
            (0.38 if slip else 0.26, "turn5_focus_c"),
            (0.626 if slip else 0.365, "turn6_link_b"),
            (0.71 if slip else 0.433, "turn5_focus_b"),
            (0.805 if slip else 0.597, "turn6_link_a"),
            (0.925 if slip else 0.7, "turn5_focus_a"),
        ]
        slots["head_face_base"]["attachment"] = [
            {"time": t, "name": n} for t, n in view
        ]
        for field, target in (("bones", bones), ("slots", slots)):
            for name, track in old[field].items():
                if name.startswith("vfx_") and name != "vfx_ground_shadow":
                    target[name] = deepcopy(track)
        clips[key] = dict(
            old, bones=bones, slots=slots, drawOrder=deepcopy(template["drawOrder"][:1])
        )


def barrier(rig, channel):
    # Put the existing face of the shield just ahead of the crossed
    # blades. Its rim must stay clear of the eyes during the recoil.
    clip = rig["animations"]["card_defend"]
    for name, x, y, radius, alpha in (
        ("prism", 364, -4, 0.94, 208),
        ("ring", 366, -4, 0.85, 104),
        ("sparks", 405, 8, 0.90, 232),
        ("wall", 364, -4, 0.88, 148),
    ):
        part = "vfx_shield_" + name
        b = clip["bones"][part]
        start, end = (k["time"] for k in (b["scale"][0], b["scale"][-1]))
        peak = 0.33 if name == "sparks" else 0.265
        times = [start, peak, 0.372, end]
        b["translate"] = channel(
            times,
            [(x - 34, y + 22), (x, y), (x - 20, y - 22), (x + 12, y + 4)],
            "translate",
        )
        b["scale"] = channel(
            times,
            [
                (0.28, 0.32),
                (0.92 * radius, 1.12 * radius),
                (0.86 * radius, 1.08 * radius),
                (0.98 * radius, 1.16 * radius),
            ],
            "scale",
        )
        for frame in clip["slots"][part]["rgba"]:
            if frame["color"][-2:] != "00":
                frame["color"] = frame["color"][:6] + f"{alpha:02x}"
