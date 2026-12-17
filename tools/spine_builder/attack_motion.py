"""Bake the five attacks into the shared rig. No runtime code or gameplay events."""

from copy import deepcopy
from math import cos, pi, radians, sin

# Root travel in the ground plane, then absolute pitch of pelvis, lumbar,
# rib cage and sightline. Explicitly separate the load, transfer and brake.
# A local parent rotation must not rotate the whole body like one board.
WEIGHT = {
    "card_light_strike": [
        (0.036, -28, -50, 7, -1, -14, -10),
        (0.070, -35, -86, 10, 5, -8, -14),
        (0.104, 0, -77, 0, 7, 3, -5),
        (0.137, 52, -57, -11, -9, -17, -6),
        (0.169, 79, -41, -13, -20, -28, -2),
        (0.199, 74, -28, -7, -12, -17, 8),
        (0.240, 47, -18, 3, 4, 3, 14),
        (0.292, 18, -49, 10, 11, 6, 5),
        (0.345, 3, -67, 9, 1, -10, -7),
        (0.413, -20, -53, -1, 3, 9, 1),
        (0.507, -8, -22, -4, -1, 6, 5),
        (0.574, 4, -22, 2, -4, -5, -3),
    ],
    "card_heavy_predator": [
        (0.028, -16, -56, 6, -7, -22, -12),
        (0.064, -51, -132, 11, -6, -31, -21),
        (0.092, -47, -154, 7, 0, -17, -18),
        (0.120, -5, -133, -6, 3, -14, -9),
        (0.151, 90, -107, -12, -15, -33, -3),
        (0.176, 145, -121, -14, -32, -47, -10),
        (0.199, 169, -141, -11, -36, -53, -20),
        (0.234, 174, -153, -8, -28, -49, -22),
        (0.287, 151, -158, -4, -14, -31, -11),
        (0.341, 113, -135, 3, -5, -18, -5),
        (0.415, 70, -92, 8, -2, -18, -12),
        (0.509, 55, -108, 6, -9, -21, -16),
        (0.604, 25, -75, -3, 0, 5, 3),
        (0.712, -14, -39, -4, 3, 12, 6),
        (0.817, -8, -22, 2, -5, -8, -6),
    ],
    "card_combo_skewer": [
        (0.040, -38, -65, 8, 4, -5, -8),
        (0.067, -31, -94, 4, 9, 10, 3),
        (0.095, 16, -82, -10, 0, 6, 1),
        (0.128, 91, -89, -18, -18, -23, -7),
        (0.155, 135, -107, -15, -28, -39, -11),
        (0.197, 132, -109, -8, -16, -29, -4),
        (0.255, 82, -99, 0, -8, -19, -8),
        (0.315, 54, -86, 5, 1, -9, -2),
        (0.369, 36, -91, 8, -4, -16, -5),
        (0.420, 15, -79, 5, -6, -12, -8),
        (0.467, -8, -42, -4, 1, 7, 3),
    ],
    "card_combo_return": [
        (0.030, 19, -99, 10, -7, -22, -10),
        (0.063, 14, -104, 12, 3, -9, -10),
        (0.102, 43, -84, 9, 7, 0, 4),
        (0.129, 81, -62, 1, -1, -8, 9),
        (0.159, 110, -71, -8, -13, -23, 5),
        (0.203, 119, -93, -10, -20, -26, 5),
        (0.253, 86, -94, -2, -11, -13, 6),
        (0.308, 62, -103, 5, -3, -13, -1),
        (0.346, 51, -117, 8, -7, -18, -10),
        (0.369, 38, -118, 6, -7, -18, -12),
        (0.426, 15, -86, -6, -9, -6, -3),
        (0.473, -9, -42, -4, 1, 8, 4),
    ],
    "card_combo_drive": [
        (0.052, 9, -139, 8, -1, -8, -12),
        (0.083, 27, -144, 0, 5, 2, -3),
        (0.11, 90, -111, -14, -12, -22, -4),
        (0.134, 145, -120, -16, -24, -34, -8),
        (0.155, 170, -140, -16, -32, -48, -11),
        (0.185, 182, -154, -12, -34, -51, -17),
        (0.229, 173, -157, -9, -25, -43, -16),
        (0.285, 129, -139, -4, -14, -27, -6),
        (0.352, 74, -117, 2, -9, -23, -8),
        (0.417, 28, -88, 5, -7, -17, -13),
        (0.481, -7, -42, -3, 4, 10, 4),
        (0.539, -6, -25, 2, -5, -3, -4),
    ],
}

# Front shoe describes a lifted ellipse followed by a planted phase.
# Start X, planted X, lift, touch, withdraw, settle, lift height, return height, rear tilt.
# Lift -> touch, withdraw -> settle; the two middle thrusts share a plant.
STEPS = (
    (0, 66, 0.041, 0.145, 0.353, 0.533, 27, 19, 10),
    (0, 159, 0.042, 0.156, 0.481, 0.707, 48, 33, 22),
    (0, 88, 0.025, 0.126, 0.374, 0.505, 27, 18, 17),
    (88, 88, 0.0, 0.0, 0.374, 0.512, 0, 20, 15),
    (88, 171, 0.028, 0.131, 0.358, 0.525, 30, 36, 25),
)
# Per strike: peak in the original arm arcs, shoulder lead, knife lag,
# and lateral uncoiling of the near / far shoulders in chest space.
THROW = (
    (0.18, 0.019, 0.014, -12, 14),
    (0.195, 0.012, 0.016, -16, 9),
    (0.158, 0.018, 0.009, -12, 12),
    (0.158, 0.006, 0.006, 8, -7),
    (0.158, 0.012, 0.013, 8, 13),
)


def clamp(v, lo=0.0, hi=1.0):
    return max(lo, min(hi, v))


def smooth(v):
    x = clamp(v)
    return x * x * (3 - 2 * x)


def footwork(i, length, b, channel, signal):
    start, reach, lift, touch, withdraw, settle, height, fall, heel = STEPS[i]
    strike = THROW[i][0]
    # Evaluate the rigid toe pivot over the curve instead of interpolating
    # just the end points of the roll. No ankle slide during the plant.
    ts = [0, max(0.025, touch - 0.074), strike - 0.048, strike + 0.033, withdraw - 0.032, settle, length]
    roll = channel(ts, [0.0, 0.0, -0.76 * heel, -heel, 0.0, 0.0, 0.0], "rotate")
    times = sorted(set(ts) | {round(n / 80, 5) for n in range(1, int(80 * withdraw))})
    pivot = 40 - 55j
    offsets = []
    for t in times:
        angle = radians(signal(t, roll, "rotate")[0])
        z = pivot * (1 - complex(cos(angle), sin(angle)))
        offsets.append((z.real, z.imag))
    b["ik_foot_r"] = {"rotate": roll, "translate": channel(times, offsets, "translate")}
    # A foot leaves the floor heel first and settles toe first.
    tkeys = [0.0, withdraw, settle, length]
    if height:
        tkeys.extend([lift, touch])
    for a, z in ((lift, touch), (withdraw, settle)):
        if z > a:
            tkeys.extend([a + (z - a) * q for q in (0.17, 0.38, 0.55, 0.78, 0.91)])
    times = sorted(tkeys)
    xy = []
    pitch = []
    for t in times:
        up = clamp((t - lift) / (touch - lift)) if height else 1.0
        back = clamp((t - withdraw) / (settle - withdraw))
        h1 = sin(up * pi)
        h2 = sin(back * pi)
        x = (start + (reach - start) * smooth(up)) * (1 - smooth(back))
        y = height * h1 * h1 + fall * h2 * h2
        xy.append((x, y))
        pitch.append(14 * h1 * h1 * (1.8 - 2 * up) - 8 * h2 * h2)
    b["ik_foot_l"] = {
        "rotate": channel(times, pitch, "rotate"),
        "translate": channel(times, xy, "translate"),
    }


def animate(rig, channel, signal):
    """Compile the body pass after expression, retaining the original slots and events."""
    previous = None
    for i, (name, beats) in enumerate(WEIGHT.items()):
        clip = rig["animations"][name]
        b = clip["bones"]
        _bake(i, beats, b, previous, channel, signal)
        previous = b


def _bake(i, beats, b, previous, channel, signal):
    source = deepcopy(b)
    end = source["body_root"]["translate"][-1]["time"]
    follow = i in (3, 4)
    strike, lead, lag, near, far = THROW[i]
    footwork(i, end, b, channel, signal)

    def start_value(bone, typ):
        if follow and typ in previous[bone]:
            return signal(0.369, previous[bone][typ], typ)
        return signal(0, source[bone][typ], typ)

    def write(bone, typ, times, values):
        first = start_value(bone, typ)
        last = signal(end, source[bone][typ], typ)
        if typ == "rotate":
            first, last = first[0], last[0]
        b[bone][typ] = channel([0, *times, end], [first, *values, last], typ)

    times = [r[0] for r in beats]
    write("body_root", "translate", times, [(q[1], q[2]) for q in beats])
    for bone, j in [("hip", 3), ("spine_lower", 4), ("chest", 5)]:
        write(bone, "rotate", times, [r[j] - (r[j - 1] if j > 3 else 0) for r in beats])
    for bone, w in [("neck", 0.43), ("head", 0.57)]:
        write(bone, "rotate", times, [(r[6] - r[5]) * w for r in beats])

    # Proximal joints get ahead of contact. The wrist and tip run on after
    # the elbow brakes. Return to the original hold before handoff.
    def pulse(t):
        return smooth(t / (strike - 0.045)) * smooth((strike + 0.146 - t) / 0.122)

    def turn(t):
        return pulse(t) - 0.64 * smooth(t / 0.047) * smooth((0.11 - t) / 0.056)

    for side, travel in (("l", far), ("r", near)):
        upper = f"arm_{side}_upper"
        for bone, offset in [
            (upper, lead),
            (f"arm_{side}_forearm", lead * 0.24),
            (f"hand_{side}", -lag * 0.42),
            (f"dagger_{side}", -lag),
        ]:
            for typ in ("rotate", "translate") if bone == upper else ("rotate",):
                original = source[bone][typ]
                ts = [row["time"] for row in original[1:-1]]
                moved = [t - offset * pulse(t) for t in ts]
                values = []
                for t, u in zip(ts, moved):
                    v = signal(t, original, typ)
                    z = turn(u)
                    if typ == "translate":
                        values.append((v[0] + travel * z, v[1] + (4 if side == "l" else -5) * z))
                    else:
                        if bone == upper:
                            delta = travel * 0.42 * z
                        elif bone.startswith("dagger_"):
                            delta = (
                                (17 if i == 0 and side == "l" else -8 if side == "l" else 3)
                                * pulse(u)
                                * clamp((u - strike) / 0.05, -1, 1)
                            )
                        else:
                            delta = 0
                        values.append(v[0] + delta)
                write(bone, typ, moved, values)

    # Finite travel in a narrow time window gives a bounded impulse to the
    # secondary chains. The tips lag the roots, then settle in the opposite
    # direction. All of this is baked, with no simulation during gameplay.
    def impulse(t, delay):
        def pos(x):
            return complex(*signal(clamp(x, 0, end), b["body_root"]["translate"], "translate"))

        d = pos(t - delay) - pos(t - delay - 0.07)
        return clamp((d.real - 0.44 * d.imag) / 105, -1, 1) * smooth((end - t) / 0.12)

    groups = [
        (
            ("hair_back_root", "hair_back_c1", "hair_back_c2", "hair_back_c3", "hair_back_c4"),
            -3.0,
            0.015,
        ),
        (("hair_back_u1", "hair_back_u2", "hair_lower_l1", "hair_lower_l2"), -4.0, 0.024),
        (
            (
                "hair_side_lock_near_1",
                "hair_side_lock_near_2",
                "hair_side_lock_far_1",
                "hair_side_lock_far_2",
            ),
            -5.0,
            0.018,
        ),
        (("tail_1", "tail_2", "tail_3", "tail_4", "tail_5"), -5.0, 0.015),
        (("coat_l_1", "coat_l_2", "coat_l_3", "coat_r_1", "coat_r_2", "coat_r_3"), -4.0, 0.018),
        (("skirt_apron", "skirt_ruffles", "potion_flask_hip"), -8.0, 0.026),
        (("action_tip_l", "action_tip_r"), -6.0, 0.008),
    ]
    for chain, weight, lagstep in groups:
        for idx, bone in enumerate(chain):
            old = source[bone]["rotate"]
            ts = [row["time"] for row in old[1:-1]]
            weight_here = weight if bone != "action_tip_r" else -weight
            delay = lagstep * (idx % 3 if bone.startswith("coat_") else idx)
            values = [signal(t, old, "rotate")[0] + weight_here * impulse(t, delay) for t in ts]
            write(bone, "rotate", ts, values)
