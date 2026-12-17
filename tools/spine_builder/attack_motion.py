"""Bake the five attacks into the shared rig. No runtime code or gameplay events."""

from copy import deepcopy
from math import cos, pi, radians, sin

# Root travel in the ground plane, then absolute pitch of pelvis, lumbar,
# rib cage and sightline. Explicitly separate the load, transfer and brake.
# A local parent rotation must not rotate the whole body like one board.
WEIGHT = {
    "card_light_strike": [
        (0.036, -14, -42, 4, 1, -4, -4),
        (0.072, -17, -70, 8, 3, -9, -6),
        (0.103, 10, -85, 2, -3, -11, -8),
        (0.132, 62, -85, -11, -7, -13, -6),
        (0.158, 110, -81, -17, 2, 2, -2),
        (0.186, 133, -70, -21, 10, 13, 5),
        (0.214, 127, -61, -15, 10, 15, 6),
        (0.261, 85, -46, -7, 7, 10, 5),
        (0.322, 41, -44, 0, 2, 1, 0),
        (0.407, 2, -50, 5, -3, -5, -4),
        (0.511, -10, -33, 2, -2, -4, -1),
        (0.589, 1, -21, -1, -1, -3, 1),
    ],
    "card_heavy_predator": [
        (0.026, -8, -43, 2, 0, -5, -5),
        (0.054, -14, -82, 7, 2, 1, -7),
        (0.076, 0, -104, 4, 2, 4, -8),
        (0.097, 61, -121, -6, -3, -7, -5),
        (0.124, 155, -130, -17, -20, -25, -5),
        (0.152, 217, -147, -13, -35, -44, -8),
        (0.181, 234, -159, -12, -40, -49, -12),
        (0.21, 235, -162, -8, -40, -50, -14),
        (0.246, 211, -149, -4, -36, -44, -12),
        (0.304, 168, -124, 2, -24, -31, -9),
        (0.38, 112, -104, 7, -10, -17, -7),
        (0.475, 64, -81, 5, -5, -11, -4),
        (0.575, 24, -60, 0, -1, -5, -1),
        (0.674, -7, -35, -3, 2, 2, 2),
        (0.804, -4, -23, -1, 0, -2, -1),
    ],
    "card_combo_skewer": [
        (0.038, -12, -35, -2, -1, -4, -3),
        (0.066, -16, -49, -4, 1, -1, 0),
        (0.096, 4, -55, -1, 2, -2, -1),
        (0.132, 42, -52, 4, -1, -11, -3),
        (0.16, 52, -54, 5, -5, -16, -3),
        (0.196, 43, -56, 6, -6, -14, -4),
        (0.249, 18, -50, 3, -1, -6, -2),
        (0.315, -4, -46, -1, 2, 0, 0),
        (0.369, -7, -47, -4, 2, 1, 0),
        (0.44, -6, -34, -3, 1, -2, 0),
    ],
    "card_combo_return": [
        (0.037, 8, -49, -2, -2, -7, -4),
        (0.073, 14, -53, -1, -5, -8, -4),
        (0.108, -6, -47, -4, -2, -1, 0),
        (0.144, -25, -42, -8, 3, 8, 3),
        (0.171, -24, -46, -9, 7, 12, 4),
        (0.209, -13, -55, -9, 6, 9, 1),
        (0.252, 6, -67, -3, 2, 1, -3),
        (0.311, 11, -65, 1, -3, -7, -4),
        (0.37, 5, -57, 4, -4, -7, -3),
        (0.44, -4, -37, 2, 1, -1, 0),
    ],
    "card_combo_drive": [
        (0.033, -8, -67, 5, -2, -5, -6),
        (0.064, 3, -81, 8, 1, -3, -6),
        (0.095, 58, -95, 3, -5, -12, -4),
        (0.13, 131, -102, -7, -18, -26, -5),
        (0.16, 179, -110, -12, -27, -33, -7),
        (0.185, 202, -117, -8, -30, -34, -9),
        (0.231, 181, -112, -3, -26, -30, -8),
        (0.293, 134, -98, 2, -14, -21, -6),
        (0.363, 81, -82, 6, -7, -11, -5),
        (0.421, 42, -64, 4, -4, -6, -2),
        (0.498, 8, -35, 0, 1, -2, 1),
        (0.558, -4, -23, -1, 0, -3, -1),
    ],
}

# Lead foot start / plant, lift / contact / release / return,
# step height, recovery height and peak heel roll of the trailing leg.
STEPS = (
    (0, 103, 0.041, 0.143, 0.313, 0.532, 19, 11, 16),
    (0, 275, 0.043, 0.143, 0.31, 0.59, 32, 20, 18),
    (0, 39, 0.042, 0.12, 0.381, 0.504, 8, 7, 0),
    (39, 39, 0.0, 0.0, 0.379, 0.51, 0, 9, 0),
    (39, 228, 0.038, 0.143, 0.336, 0.54, 24, 16, 16),
)
STRIKES = (0.18, 0.160, 0.158, 0.158, 0.158)

# Side-view bearings in the rib frame, in degrees. The leading knife
# is aimed independently as the elbow opens. The rear hand turns out
# with the shoulder. Its palm and handle are attached to the dagger
# itself, so the final number controls their joint roll in projection.
# Time, lead upper / forearm / blade, near upper / forearm / grip roll.
ARCS = (
    (
        (0.04, -66, -46, 21, -132, 22, -55),
        (0.076, -79, -53, -4, -131, 14, -44),
        (0.11, -74, -43, -14, -139, -24, -16),
        (0.135, -59, -18, -8, -153, -73, 16),
        (0.158, -22, 15, 16, -153, -113, 47),
        (0.187, 3, 33, 30, -154, -138, 70),
        (0.211, 6, 33, 26, -158, -132, 73),
        (0.257, -5, 25, 31, -148, -108, 52),
        (0.319, -28, 14, 40, -144, -71, 11),
        (0.407, -54, -16, 36, -141, -30, -21),
        (0.484, -63, -35, 29, -138, 1, -41),
        (0.567, -70, -37, 33, -133, 21, -58),
    ),
    (
        (0.036, -42, -5, 63, -132, 16, -50),
        (0.061, -17, 21, 88, -123, 11, -34),
        (0.078, 6, 36, 102, -123, 2, -23),
        (0.096, 15, 36, 90, -137, -20, 4),
        (0.113, 17, 37, 69, -145, -49, 37),
        (0.132, 9, 26, 36, -153, -87, 72),
        (0.15, 0, 17, 9, -158, -122, 123),
        (0.17, -4, 9, 8, -157, -138, 144),
        (0.21, -9, 6, 1, -153, -137, 144),
        (0.25, -21, -5, -6, -154, -116, 121),
        (0.301, -48, -21, -4, -148, -96, 61),
        (0.38, -73, -39, 4, -140, -57, 17),
        (0.489, -75, -43, 11, -124, -17, -14),
        (0.61, -63, -20, 27, -130, 0, -38),
        (0.772, -62, -33, 40, -132, 23, -56),
    ),
    (
        (0.045, -72, -37, 16, -132, 12, -44),
        (0.081, -72, -28, -2, -128, -14, -17),
        (0.113, -58, -10, 5, -135, -53, 8),
        (0.156, -43, 2, 23, -142, -94, 29),
        (0.192, -46, 3, 24, -144, -91, 30),
        (0.25, -56, -12, 19, -145, -62, 6),
        (0.311, -59, -21, 21, -148, -36, -7),
        (0.368, -56, -24, 17, -146, -30, -11),
        (0.438, -65, -34, 32, -138, 11, -47),
    ),
    (
        (0.044, -39, -10, 10, -140, -31, -6),
        (0.078, -34, -17, 2, -132, -39, -1),
        (0.118, -54, -37, -17, -135, -59, 16),
        (0.159, -75, -44, -27, -138, -82, 39),
        (0.185, -79, -41, -22, -137, -80, 41),
        (0.229, -76, -31, -4, -136, -67, 30),
        (0.304, -64, -19, 17, -134, -36, 4),
        (0.377, -59, -17, 20, -136, -23, -8),
        (0.451, -64, -27, 32, -138, 11, -47),
    ),
    (
        (0.041, -76, -25, 11, -124, -14, -4),
        (0.076, -79, -33, 3, -115, -8, 0),
        (0.114, -50, -10, 12, -133, -33, 8),
        (0.144, -12, 14, 28, -154, -81, 42),
        (0.166, 6, 23, 34, -154, -112, 91),
        (0.193, 15, 27, 35, -160, -125, 106),
        (0.234, 15, 23, 32, -161, -116, 97),
        (0.296, -9, 6, 25, -152, -70, 43),
        (0.378, -42, -17, 16, -141, -34, -8),
        (0.463, -61, -32, 20, -136, -10, -21),
        (0.536, -67, -36, 35, -132, 21, -56),
    ),
)


def armwork(i, b, write, end, channel, previous, signal):
    # The painted socket follows 16% of the shoulder's sideways motion,
    # 9% vertically. Solve in chest space so its distance from the elbow
    # stays consistent. No nonuniform scaling of the arm or either blade.
    arcs = ARCS[i]
    times = [row[0] for row in arcs]
    # The near forearm is foreshortened in the setup drawing. Extend
    # along its existing axis, keeping the hand and weapon at unit scale.
    axis = 29.344 - 36.679j
    step = 33 * axis / abs(axis)
    initial = signal(0.369, previous["hand_r"]["translate"], "translate") if i in (3, 4) else (0, 0)
    # Shorten each arm in perspective as it returns to the guard.
    fold, rest = ((0.438, 0.60), (0.54, 0.83), (0.375, 0.49), (0.39, 0.50), (0.409, 0.57))[i]
    b["hand_r"]["translate"] = channel(
        [0, 0.064, fold, rest],
        [initial, (step.real, step.imag), (step.real, step.imag), (0, 0)],
        "translate",
    )
    for side in "lr":
        near = side == "r"
        base = -52.399 + 46.353j if near else 52.399 + 0j
        root = -37 + 30j if near else 31 + 25j
        if near and i == 3:
            root = -45 + 32j
        elbow = -65.217 - 18.138j if near else 20.073 - 44.257j
        shoulder = "arm_" + side + "_upper"
        b[shoulder].pop("scale", None)
        rot, drift, flex, grasp, point = [], [], [], [], []
        for row in arcs:
            u, f, d = row[4:] if near else row[1:4]
            theta = u + (164.46 if near else 65.6)
            rot.append(theta)
            length = 69 if near else 61
            if near and i in (0, 1, 4):
                # As the back shoulder opens the upper arm rotates into the picture plane.
                opened = smooth((row[0] - 0.10) / 0.065) * smooth((0.35 - row[0]) / 0.11)
                length += (12 if i == 1 else 7) * opened
            projected = length * complex(cos(radians(u)), sin(radians(u)))
            p = root + projected - base - elbow * complex(cos(radians(theta)), sin(radians(theta)))
            drift.append((p.real / 0.84, p.imag / 0.91))
            angle = f + (51.34 if near else 51.01)
            flex.append(angle - theta)
            grip = angle + d if near else d - 37
            grasp.append((grip - angle) * 0.55)
            point.append((grip - angle) * 0.45)
        write(shoulder, "rotate", times, rot)
        write(shoulder, "translate", times, drift)
        write("arm_" + side + "_forearm", "rotate", times, flex)
        write("hand_" + side, "rotate", times, grasp)
        write("dagger_" + side, "rotate", times, point)


def clamp(v, lo=0.0, hi=1.0):
    return max(lo, min(hi, v))


def smooth(v):
    x = clamp(v)
    return x * x * (3 - 2 * x)


def footwork(i, length, b, channel, signal):
    start, reach, lift, touch, withdraw, settle, height, fall, heel = STEPS[i]
    strike = STRIKES[i]
    # Evaluate the rigid toe pivot over the curve instead of interpolating
    # just the end points of the roll. No ankle slide during the plant.
    ts = [
        0,
        max(0.025, touch - 0.050),
        max(touch, strike - 0.012),
        strike + 0.036,
        withdraw - 0.032,
        settle,
        length,
    ]
    roll = channel(ts, [0.0, 0.0, -0.76 * heel, -heel, 0.0, 0.0, 0.0], "rotate")
    times = sorted({round(t, 5) for t in ts} | {round(n / 80, 5) for n in range(1, int(80 * withdraw))})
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
        pitch.append(7 * h1 * h1 * (1.8 - 2 * up) - 5 * h2 * h2)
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

    armwork(i, b, write, end, channel, previous, signal)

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
