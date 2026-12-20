"""Lead the Predator recovery with the planted leg and turn the ribs back over the pelvis."""


def spring(rig, channel, signal):
    clip = rig["animations"]["card_heavy_predator"]
    b = clip["bones"]
    t = [
        0,
        0.084,
        0.112,
        0.145,
        0.17,
        0.19,
        0.213,
        0.246,
        0.277,
        0.300,
        0.317,
        0.347,
        0.383,
        0.422,
        0.48,
        0.54,
        0.96,
    ]
    pelvis = [
        0,
        0,
        0.13,
        0.6,
        0.94,
        1,
        0.97,
        0.75,
        0.56,
        0.4,
        0.22,
        0.10,
        0.03,
        0,
        0,
        0,
        0,
    ]
    ribs = [
        0,
        0,
        0.04,
        0.48,
        0.84,
        1,
        1,
        0.86,
        0.63,
        0.42,
        0.27,
        0.12,
        0.03,
        0,
        0,
        0,
        0,
    ]
    elbow = [0, 0, 0.17, 0.68, 0.98, 1, 0.94, 0.68, 0.32, 0.12, 0.04, 0, 0, 0, 0, 0, 0]
    lead = [
        0,
        0,
        0.06,
        0.49,
        0.89,
        1,
        1,
        0.91,
        0.69,
        0.57,
        0.51,
        0.50,
        0.47,
        0.37,
        0.17,
        0,
        0,
    ]

    def add(name, load, x, y=None):
        kind = "translate" if y is not None else "rotate"
        base = b[name][kind]
        values = [k * x if y is None else (k * x, k * y) for k in load]
        delta = channel(t, values, kind)
        times = sorted(set(t) | {k["time"] for k in base})

        def sample(time):
            a = signal(time, base, kind)
            d = signal(time, delta, kind)
            return a[0] + d[0] if y is None else (a[0] + d[0], a[1] + d[1])

        b[name][kind] = channel(times, [sample(s) for s in times], kind)

    add("body_root", pelvis, 7, -17)
    add("hip", pelvis, -5)
    add("spine_lower", ribs, -15)
    add("chest", ribs, -1.5)
    add("neck", ribs, 21.5)
    # Extend the trailing arm from the scapula. The wrist is in the
    # same frame as the cuff throughout the arc.
    add("arm_r_upper", elbow, 20)
    add("arm_r_upper", elbow, -11, -25)
    add("arm_r_forearm", elbow, 9)
    for name in ("hand_r", "turn4_hem_r"):
        add(name, elbow, 6, -13)
    add("hand_r", elbow, -9)
    # Compensate for the lower shoulder to keep the tip off the floor.
    add("arm_l_upper", ribs, 34)
    add("arm_l_upper", ribs, -12, 1)
    add("arm_l_forearm", ribs, 5)
    add("arm_l_forearm", lead, -6, 10)
    add("hand_l", ribs, -11.8)

    add("turn4_socket_l", ribs, -15, 8)
    add("turn4_socket_l", ribs, 12)
    add("ribbon_r_2", ribs, 12)
    add("ribbon_r_1", ribs, 6)

    add("turn4_fall_l", ribs, -7, 8)
    add("turn4_hem_l", ribs, -7, 10)
    add("turn4_fold_l", ribs, -2, 4)

    # Lift at the roots first, let the outer locks crest after contact.
    crown = [
        0,
        0,
        0.08,
        0.61,
        0.91,
        1,
        0.95,
        0.68,
        0.35,
        0.16,
        0.05,
        -0.13,
        -0.18,
        -0.13,
        0,
        0,
        0,
    ]
    wave = [
        0,
        0,
        0,
        0.17,
        0.64,
        0.9,
        1,
        0.91,
        0.64,
        0.32,
        0.19,
        0,
        -0.2,
        -0.24,
        -0.12,
        0,
        0,
    ]
    add("hair_back_root", crown, -17)
    add("hair_back_c1", crown, -8)
    add("hair_back_u1", wave, -3)
    add("hair_back_c2", wave, 6)
    add("hair_back_c3", wave, 9)
    add("hair_back_c4", wave, 13)
    add("hair_back_root", crown, -25, 10)
    add("arm_r_forearm", ribs, -11, -6)
