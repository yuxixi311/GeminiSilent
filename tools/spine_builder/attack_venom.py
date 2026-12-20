"""Three Silent card motions. Apply after the R19 stance and contact pass."""

from copy import deepcopy

# Seconds, body offset, pelvis, back, rib cage, gaze (world angles), recoil.
# One continuous transfer. Let the hips initiate the throw and the palm
# finish it. The right fingertip meets the stopper at 0.21 s.
_DOSE = [
    (0.058, -11, -32, 2, 1, -2, -3, 6),
    (0.121, -33, -66, 8, 4, -1, -8, 12),
    (0.163, -38, -77, 5, -2, -6, -10, 8),
    (0.201, -28, -68, -1, 0, 1, -6, 0),
    (0.228, -10, -55, -5, 1, 6, 0, -7),
    (0.259, 13, -40, -3, 4, 10, 6, -16),
    (0.295, 38, -41, -5, 0, 4, 5, -15),
    (0.345, 57, -58, -10, -11, -12, -4, -9),
    (0.397, 62, -78, -14, -19, -23, -9, 2),
    (0.453, 55, -87, -12, -20, -26, -12, 12),
    (0.523, 33, -77, -5, -11, -19, -10, 14),
    (0.620, 6, -53, 2, 0, -4, -3, 7),
    (0.727, -16, -38, 7, 9, 9, 2, -6),
    (0.811, -22, -37, 5, 8, 11, 1, -8),
    (0.923, -15, -48, 0, 0, -2, -6, 4),
    (1.044, 2, -53, -5, -8, -11, -10, 6),
    (1.158, 5, -30, -2, -3, -2, 0, -4),
    (1.224, 2, -26, 0, 0, 0, 0, -2),
]
_STING = [
    (0.061, -31, -52, -5, -5, -3, -6, 13),
    (0.091, -27, -69, -6, -10, -13, -7, 15),
    (0.151, 38, -61, -8, -16, -23, -9, -14),
    (0.197, 45, -65, -8, -18, -26, -10, -10),
    (0.265, 39, -60, -7, -15, -23, -8, 3),
    (0.377, 29, -54, -6, -13, -18, -7, 8),
    (0.529, 11, -46, -5, -10, -12, -8, 12),
    (0.627, -8, -40, -2, -4, -2, -5, 9),
    (0.72, -16, -27, 0, 2, 6, 0, -4),
    (0.895, 3, -24, -1, -4, -6, -3, 3),
]
_FAN = [
    (0.133, -8, -54, -4, -11, -15, -10, 10),
    (0.252, -31, -80, -8, -14, -19, -15, 14),
    (0.391, -38, -83, -6, -10, -12, -9, 8),
    (0.501, -14, -53, 0, 1, 5, 2, -9),
    (0.655, 3, -20, 3, 9, 13, 7, -16),
    (0.727, 16, -22, 1, 4, 8, 2, -8),
    (0.867, 32, -36, -2, -6, -10, -5, 9),
    (1.047, 4, -58, -4, -12, -15, -10, 9),
    (1.182, -10, -25, -1, 0, 2, 1, -6),
]
# Time, humerus, forearm (chest space), hand or blade bearing, shoulder offset.
# Far casting hand has a seventh field, the absolute bottle angle.
_DOSE_L = [
    (0.060, -27, -8, -24, -2, 6, 0),
    (0.126, -40, -43, -84, -9, 5, 0),
    (0.171, -56, -3, -39, -24, 8, 8),
    (0.198, -52, 16, -9, -38, 13, 23),
    (0.214, -48, 20, -5, -43, 13, 25),
    (0.236, -27, 42, 0, -24, 14, 14),
    (0.262, 14, 73, 25, 3, 14, -31),
    (0.289, 55, 86, 23, 13, 12, -66),
    (0.322, 83, 84, 5, 19, 10, -99),
    (0.368, 80, 72, -25, 21, 10, -131),
    (0.427, 60, 54, -63, 15, 7, -157),
    (0.490, 38, 40, -69, 11, 4, -160),
    (0.568, 14, 44, -38, 3, 7, -112),
    (0.686, -3, 58, 7, -4, 11, -26),
    (0.772, -19, 49, 2, -10, 10, 5),
    (0.870, -31, 23, -18, -10, 8, 11),
    (0.982, -36, -18, -58, -7, 5, 4),
    (1.047, -33, -34, -74, -6, 6, 0),
    (1.173, -19, 17, -5, -4, 7, 0),
]
_DOSE_R = [
    (0.078, 46, 51, 7, -3, -20),
    (0.139, 46, 35, -6, 7, -17),
    (0.190, 46, 34, -6, 15, -18),
    (0.205, 47, 33, -5, 17, -20),
    (0.216, 48, 36, -2, 18, -21),
    (0.242, 46, 54, 25, 13, -10),
    (0.283, 36, 54, 16, 3, -8),
    (0.326, 18, 32, -21, -12, -12),
    (0.392, 1, 0, -70, -19, -16),
    (0.471, -8, -33, -115, -20, -18),
    (0.545, -6, -45, -125, -20, -14),
    (0.626, 8, -36, -87, -18, -10),
    (0.710, 21, -17, -36, -11, -8),
    (0.788, 34, -3, -42, -6, -10),
    (0.867, 44, 14, -35, -4, -19),
    (0.962, 48, 49, 4, -3, -22),
    (1.106, 42, 66, 18, -5, -26),
]
_STING_L = [
    (0.064, -51, 37, 16, -16, 11),
    (0.104, 5, 61, -8, 4, 9),
    (0.149, 71, 75, -11, 19, 4),
    (0.196, 79, 77, -12, 21, 3),
    (0.267, 70, 75, -11, 18, 5),
    (0.379, 30, 57, -7, 7, 8),
    (0.522, -13, 33, 1, -7, 0),
    (0.632, -30, 39, 31, -10, 9),
    (0.727, -35, 44, 58, -11, 10),
    (0.885, -7, 32, 41, 1, 6),
]
_STING_R = [
    (0.071, 61, 68, -141, -14, -8),
    (0.15, 10, 24, -169, -20, -9),
    (0.21, -4, 17, -176, -21, -6),
    (0.345, 3, 29, -169, -16, -15),
    (0.492, 24, 51, -140, -8, -25),
    (0.646, 52, 75, -118, 1, -27),
    (0.776, 44, 65, -131, -4, -28),
]
_FAN_L = [
    (0.142, -32, -39, -76, -6, 6, 0),
    (0.252, -22, 0, -19, -3, -1, -5),
    (0.387, 6, 27, -22, 2, 0, -15),
    (0.487, 33, 44, -17, 6, 5, -38),
    (0.632, 89, 100, 24, 10, 9, -59),
    (0.686, 94, 104, 24, 12, 10, -80),
    (0.793, 68, 69, -8, 12, 7, -110),
    (0.91, 30, 44, -13, 5, 4, -47),
    (1.103, -33, -38, -75, -5, 6, 0),
    (1.189, -18, 17, -6, -2, 6, 0),
]
_FAN_R = [
    (0.143, 54, 72, 5, 2, -21),
    (0.263, 47, 78, 16, 6, -18),
    (0.375, 49, 80, 7, 11, -9),
    (0.492, 18, 30, -55, -7, -7),
    (0.613, -14, -36, -119, -13, 1),
    (0.697, -32, -61, -151, -16, 3),
    (0.787, -25, -49, -148, -13, 0),
    (0.935, 12, 11, -72, -6, -8),
    (1.083, 49, 55, 12, -5, -24),
    (1.177, 48, 72, 25, -5, -28),
]


def apply(rig, channel, signal):
    from attack_views import anchor_arms, support

    clips = rig["animations"]
    rest = clips["card_light_strike"]
    for suffix, end, beats, near, far in [
        ("deadly_poison", 1.32, _DOSE, _DOSE_R, _DOSE_L),
        ("poisoned_stab", 1.04, _STING, _STING_R, _STING_L),
        ("haze", 1.32, _FAN, _FAN_R, _FAN_L),
    ]:
        key = "card_brew_" + suffix
        old = clips[key]
        cast = suffix != "poisoned_stab"
        bones = {}
        for name, tracks in rest["bones"].items():
            bones[name] = {}
            for kind, frames in tracks.items():
                val = signal(0, frames, kind)
                value = val[0] if kind == "rotate" else val
                bones[name][kind] = channel([0, end], [value, value], kind)

        def emit(name, times, values, kind="rotate", *, bones=bones, end=end):
            base = signal(0, bones[name][kind], kind)
            v = base[0] if kind == "rotate" else base
            bones[name][kind] = channel([0, *times, end], [v, *values, v], kind)

        ts = [q[0] for q in beats]
        emit("body_root", ts, [q[1:3] for q in beats], "translate")
        for j, bone in enumerate(("hip", "spine_lower", "chest"), 3):
            emit(bone, ts, [q[j] - (q[j - 1] if j > 3 else 0) for q in beats])
        for bone, weight in (("neck", 0.4), ("head", 0.6)):
            emit(bone, ts, [(q[6] - q[5]) * weight for q in beats])
        bones["spine_lower"]["translate"] = channel(
            [0, end], [(0, 0), (0, 0)], "translate"
        )
        emit(
            "spine_lower",
            ts,
            [(0, min(0, (q[2] + 20) * 0.088)) for q in beats],
            "translate",
        )

        def pitch(t, *, bones=bones):
            return sum(
                signal(t, bones[n]["rotate"], "rotate")[0]
                for n in ("hip", "spine_lower", "chest")
            )

        for side, arcs in (("r", near), ("l", far)):
            knots = [q[0] for q in arcs]
            upper = "arm_" + side + "_upper"
            emit(upper, knots, [q[1] for q in arcs])
            emit(upper, knots, [q[4:6] for q in arcs], "translate")
            emit("arm_" + side + "_forearm", knots, [q[2] - q[1] for q in arcs])
            if cast:
                emit("hand_" + side, knots, [q[3] - pitch(q[0]) - q[2] for q in arcs])
                if side == "l":
                    bones["potion_flask_hand"] = deepcopy(
                        old["bones"]["potion_flask_hand"]
                    )
                    emit("potion_flask_hand", knots, [q[6] - q[3] - 10 for q in arcs])
                    on, off = [
                        q["time"]
                        for q in old["slots"]["potion_flask_hand"]["attachment"][1:]
                    ]
                    emit(
                        "potion_flask_hand",
                        [on, on + 0.095, off - 0.14, off],
                        [(1.16, 1.16), (1.51, 1.51), (1.51, 1.51), (1.16, 1.16)],
                        "scale",
                    )
            else:
                bias = 159.07696 if side == "r" else -37.32014
                for bone, weight in (("hand_", 0.55), ("dagger_", 0.45)):
                    emit(
                        bone + side,
                        knots,
                        [(q[3] + bias - pitch(q[0]) - q[2]) * weight for q in arcs],
                    )
        emit("hand_r", [0.068, end - 0.176], [(37, -44), (37, -44)], "translate")
        bones["turn4_hem_r"] = deepcopy({"translate": bones["hand_r"]["translate"]})
        anchor_arms(bones, end, channel, signal, 0)
        if suffix == "deadly_poison":
            # The fitted bodice rides with the rib cage. Let the sleeve
            # sockets follow the throw without pulling its neckline along.
            for side in ("r", "l"):
                track = bones["turn4_clavicle_" + side]["translate"]
                first, last = (
                    tuple(f[k] for k in ("x", "y")) for f in (track[0], track[-1])
                )
                bones["turn4_clavicle_" + side]["translate"] = channel(
                    [0, 0.045, end - 0.08, end],
                    [first, (0, 0), (0, 0), last],
                    "translate",
                )
        support(bones, end, channel, signal)
        # The ready pose carries a small cuff offset absent from the IK solver.
        for n in ("turn4_fall_r", "turn4_fold_r"):
            frames = bones[n]["translate"]
            neutral = rest["bones"][n]["translate"][0]
            delta = [neutral[k] - frames[0][k] for k in ("x", "y")]
            points = []
            for f in frames:
                w = max(0, 1 - min(f["time"], end - f["time"]) / 0.08)
                points.append((f["x"] + w * delta[0], f["y"] + w * delta[1]))
            bones[n]["translate"] = channel(
                [f["time"] for f in frames], points, "translate"
            )
        for chain, strength in [
            (("ear_cat_r", "action_tip_r"), 0.73),
            (("ear_cat_l", "action_tip_l"), -0.56),
            (("hair_back_root",), -0.45),
            (("hair_back_c1", "hair_back_c2", "hair_back_c3"), -0.11),
            (("hair_side_lock_near_1", "hair_side_lock_near_2"), -0.57),
            (("hair_side_lock_far_1", "hair_side_lock_far_2"), -0.49),
            (("coat_l_1", "coat_l_2", "coat_l_3"), -0.68),
            (("coat_r_1", "coat_r_2", "coat_r_3"), -0.73),
            (("ribbon_l_1", "ribbon_l_2", "ribbon_l_3"), -0.59),
            (("ribbon_r_1", "ribbon_r_2", "ribbon_r_3"), -0.54),
            (("tail_1", "tail_2", "tail_3", "tail_4", "tail_5"), -0.54),
            (("skirt_apron", "skirt_ruffles", "potion_flask_hip"), -0.48),
        ]:
            for j, bone in enumerate(chain):
                base = bones[bone]["rotate"][0]["value"]
                emit(
                    bone,
                    [t + 0.014 * (1 + j) for t in ts],
                    [base + strength * q[-1] for q in beats],
                )

        slots = {
            n: {k: [deepcopy(fr[0])] for k, fr in tracks.items()}
            for n, tracks in rest["slots"].items()
        }
        for n in (
            "potion_flask_hand",
            "potion_flask_nebula",
            "dagger_l",
            "dagger_r",
            "hand_l_swap",
            "hand_r_swap",
            "hand_l_fingers_front",
            "hand_r_fingers_front",
        ):
            art = slots[n]["attachment"][0]["name"]
            slots[n] = deepcopy(old["slots"][n])
            if n.endswith("_fingers_front"):
                for fr in slots[n]["attachment"]:
                    if fr.get("name"):
                        fr["name"] = art
        if suffix == "deadly_poison":
            # Release the stopper, open the palm in the backswing, then
            # curl it towards the grip before the original weapon handoff.
            slots["hand_r_swap"]["attachment"] = [
                {"time": 0.0, "name": None},
                {"time": 0.190, "name": "hand_r_point"},
                {"time": 0.321, "name": "hand_r_open_palm"},
                {"time": 0.872, "name": "hand_r_grasp_bottle"},
                {"time": 0.962, "name": None},
            ]
        for n, art in [
            ("arm_r_upper", "turn9_elbow_r" if cast else "turn11_lift_r"),
            ("torso_chest_bodice", "turn9_ready" if cast else "turn11_lift"),
            ("torso_waist_belt", "turn9_midriff" if cast else "turn11_lift_belt"),
            ("arm_l_forearm_sleeve", "turn9_cuff_l"),
        ]:
            neutral = slots[n]["attachment"][0]["name"]
            slots[n]["attachment"] += [
                {"time": 0.047, "name": art},
                {"time": round(end - 0.085, 3), "name": neutral},
            ]
        view = {
            "deadly_poison": [
                (0.052, "a"),
                (0.10, "B"),
                (0.213, "b"),
                (0.258, "C"),
                (0.687, "b"),
                (0.758, "B"),
                (0.915, "a"),
                (1.07, "A"),
            ],
            "poisoned_stab": [
                (0.046, "d"),
                (0.097, "D"),
                (0.137, "d"),
                (0.15, "E"),
                (0.345, "d"),
                (0.428, "D"),
                (0.625, "a"),
                (0.688, "A"),
            ],
            "haze": [
                (0.071, "g"),
                (0.113, "H"),
                (0.372, "g"),
                (0.49, "a"),
                (0.556, "B"),
                (0.897, "a"),
                (1.003, "A"),
            ],
        }[suffix]
        slots["head_face_base"]["attachment"] += [
            {
                "time": t,
                "name": ("turn5_focus_" if n.isupper() else "turn6_link_") + n.lower(),
            }
            for t, n in view
        ]
        for field, target in (("bones", bones), ("slots", slots)):
            for n, track in old[field].items():
                if n.startswith("vfx_") and n != "vfx_ground_shadow":
                    target[n] = deepcopy(track)
        clips[key] = dict(
            old, bones=bones, slots=slots, drawOrder=deepcopy(rest["drawOrder"][:1])
        )
    star_layer(rig)
    return rig


def star_layer(rig):
    """Depth only. Keep both companions behind the eye line during early cutovers."""
    names = [s["name"] for s in rig["slots"]]
    for action in ("card_brew_deadly_poison", "card_brew_poisoned_stab"):
        clip = rig["animations"][action]
        records = clip["drawOrder"]
        if len(records) == 2 and records[1]["time"] == 0.15:
            records = records[1:]
        if len(records) != 1:
            raise ValueError(
                "Recheck poison draw order before applying the two-star handoff"
            )
        rest = records[0]["offsets"]
        order = names.copy()
        for move in rest:
            name = move["slot"]
            order[names.index(name) + move["offset"]] = name
        if len(set(order)) != len(names):
            raise ValueError(
                "Expected explicit slot offsets from the combat pose builder"
            )
        # Keep the star behind the body without renumbering the 60+ draw
        # slots in between. This placeholder has no setup or animated image.
        vacant = "vfx_blade_back_01"
        if rig["slots"][names.index(vacant)].get("attachment") or any(
            a.get("name")
            for anim in rig["animations"].values()
            for a in anim.get("slots", {}).get(vacant, {}).get("attachment", [])
        ):
            raise ValueError("Poison star handoff needs an unused rear slot")
        star, rear = order.index("star_orb_left"), order.index(vacant)
        if not order.index("star_orb_right") < rear < order.index("hair_back_main"):
            raise ValueError("Poison star slot no longer sits behind the body")
        order[star], order[rear] = order[rear], order[star]
        start = [
            {"slot": name, "offset": order.index(name) - i}
            for i, name in enumerate(names)
            if order[i] != name
        ]
        clip["drawOrder"] = [
            {"time": 0, "offsets": start},
            {"time": 0.15, "offsets": deepcopy(rest)},
        ]
