"""Predator: extend the counter-arm and release the cloth in sequence."""

from attack_expression import grid


def bell(rig, profile=False):
    # Separate the deep bell from the gathered resting cuff. Its mouth
    # follows the wrist but floats just behind the exposed knife hand.
    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    hull, tri, uv = grid(24, 14) if profile else grid(16, 10)
    vertices = []
    for u, v in uv:
        # Local tangent of the braced forearm and transverse pleat.
        along = -24 + 72 * u - 19 * u * (1 - u)
        side = (v - 0.516) * (102 + 20 * u) - 10 * (1 - u) ** 2 - u
        if profile:
            # Open the trailing fold, keeping the binding buried in the
            # white band and the narrow wrist in the knife hand.
            flare = 4 * u * (1 - u)
            along -= 7 * (1 - u) ** 2 + 3 * (v - 0.51) * flare
            side = (v - 0.511) * (112 + 15 * flare) - 8 * (1 - u) ** 2
            side += (4 - 15 * u) * flare
        x = 0.60 * along - 0.80 * side
        y = -0.80 * along - 0.60 * side
        t = min(1, u / 0.94)
        vertices.append(1 if t in (0, 1) else 2)
        if t < 1:
            vertices.extend(
                [ids["arm_r_forearm"], round(x, 5), round(y, 5), round(1 - t, 6)]
            )
        if t > 0:
            vertices.extend(
                [ids["turn4_hem_r"], round(x - 30, 5), round(y + 35, 5), round(t, 6)]
            )
    slot = "arm_r_forearm_sleeve"
    skin = rig["skins"][0]["attachments"][slot]
    skin.pop("turn13_bell", None)
    skin.pop("turn14_silk", None)
    art = "turn17_bell" if profile else "turn15_cuff"
    skin[art] = {
        "type": "mesh",
        "path": art,
        "width": 1774,
        "height": 887,
        "uvs": [n for pair in uv for n in pair],
        "vertices": vertices,
        "triangles": tri,
        "hull": hull,
    }
    keys = rig["animations"]["card_heavy_predator"]["slots"][slot]["attachment"]
    if profile:
        keys[2:2] = [
            {"time": 0.133, "name": art},
            {"time": 0.287, "name": "turn15_cuff"},
        ]
    else:
        keys[1]["name"] = art


def wake(rig, channel, signal):
    bell(rig)
    bell(rig, profile=True)
    b = rig["animations"]["card_heavy_predator"]["bones"]

    def add(name, times, values, kind="rotate"):
        base = b[name][kind]
        delta = channel(times, values, kind)
        ts = sorted({*[k["time"] for k in base], *times})

        def sample(t):
            v = tuple(
                a + c for a, c in zip(signal(t, base, kind), signal(t, delta, kind))
            )
            return v[0] if kind == "rotate" else v

        b[name][kind] = channel(ts, [sample(t) for t in ts], kind)

    # Open the rear elbow before the body falls. The leading forearm
    # passes outside the kneecap before the recovery starts.
    load = [0, 0.079, 0.112, 0.14, 0.165, 0.185, 0.214, 0.246, 0.292, 0.34, 0.41, 0.96]
    reach = [0, 0, 0.18, 0.64, 0.94, 1, 0.99, 0.84, 0.32, 0.06, 0, 0]
    for name in ("hand_r", "turn4_hem_r"):
        add(name, load, [(42 * w, -27 * w) for w in reach], "translate")
    add("arm_l_upper", load, [(15 * w, 22 * w) for w in reach], "translate")
    add("arm_l_forearm", load, [(5 * w, -12 * w) for w in reach], "translate")
    add("turn4_socket_l", load, [(-3 * w, 12 * w) for w in reach], "translate")
    add("turn4_socket_l", load, [18 * w for w in reach])
    add("turn4_socket_l", load, [(0.72 * w, 0.08 * w) for w in reach], "scale")
    add("hand_r", load, [-16 * w for w in reach])
    add("dagger_r", load, [12 * w for w in reach])
    # Counter-rotate the rear elbow against the roll of the near shoulder.
    # The hilt rises after the elbow, while the two blade tips diverge.
    arc = [
        0,
        0.091,
        0.123,
        0.143,
        0.165,
        0.185,
        0.209,
        0.231,
        0.257,
        0.276,
        0.307,
        0.96,
    ]
    lift = [0, 0, 0.14, 0.46, 0.86, 1, 0.93, 0.57, 0.22, 0.08, 0, 0]
    sweep = [0, 0, 0.07, 0.27, 0.63, 0.91, 1, 0.82, 0.43, 0.18, 0, 0]
    add("arm_r_upper", arc, [-6 * k for k in lift])
    add("arm_r_forearm", arc, [8.5 * k for k in sweep])
    for name in ("hand_r", "turn4_hem_r"):
        add(name, arc, [(-7 * k, 1 * k) for k in sweep], "translate")
    add("hand_r", arc, [2 * k for k in sweep])
    # The roots stay attached. Carry the lift down the hair and cloth,
    # then let the weighted bottle settle about the top of its stopper.
    for group, turns, delay in [
        ("hair_back_c", [-1, -0.6, -0.25, -0.1], 0.017),
        ("coat_l_", [-6, -5, -3], 0.011),
    ]:
        for i, amount in enumerate(turns):
            dt = i * delay
            add(
                group + str(i + 1),
                [
                    0,
                    0.08 + dt,
                    0.149 + dt,
                    0.191 + dt,
                    0.23 + dt,
                    0.356 + dt,
                    0.456 + dt,
                    0.625 + dt,
                    0.81,
                    0.96,
                ],
                [amount * w for w in (0, 0, 0.56, 1, 0.89, -0.64, -0.36, 0.19, 0, 0)],
            )
    add("hair_side_lock_near_1", load, [-4 * w for w in reach])
    add(
        "hair_back_root",
        [0, 0.08, 0.135, 0.197, 0.254, 0.38, 0.51, 0.63, 0.79, 0.96],
        [0, 0, -4, -13, -10, 5, 2, -1, 0, 0],
    )
    add("coat_r_2", load, [-17 * w for w in reach])
    b["potion_flask_hip"]["translate"] = channel(
        [0, 0.091, 0.141, 0.183, 0.225, 0.268, 0.299, 0.335, 0.395, 0.5, 0.96],
        [
            (0, 0),
            (0, 0),
            (-5, 1),
            (-2, -3),
            (-2, -3),
            (-10, -7),
            (-17, -11),
            (-13, -9),
            (-5, -4),
            (0, 0),
            (0, 0),
        ],
        "translate",
    )
    add(
        "potion_flask_hip",
        [0, 0.08, 0.14, 0.19, 0.232, 0.311, 0.368, 0.441, 0.534, 0.626, 0.75, 0.96],
        [0, 0, 4, 8, 1, -16, -21, -13, 3, 6, 0, 0],
    )
