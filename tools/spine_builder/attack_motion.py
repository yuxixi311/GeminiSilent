"""Bake the five attacks into the shared rig. No runtime code or gameplay events."""

from copy import deepcopy
from math import cos, pi, radians, sin

# Root travel in the ground plane, then absolute pitch of pelvis, lumbar,
# rib cage and sightline. Explicitly separate the load, transfer and brake.
# A local parent rotation must not rotate the whole body like one board.
WEIGHT = {
    # Let the hip dip before the foot takes weight and the wrist flicks up.
    "card_light_strike": [
        (0.037, -10, -31, 3, 1, -2, -3),
        (0.074, -14, -51, 5, 3, 0, -5),
        (0.106, 7, -56, 1, 3, -3, -4),
        (0.139, 42, -46, -4, -5, -10, -3),
        (0.168, 57, -35, -6, -10, -13, -2),
        (0.201, 51, -26, -4, -8, -9, 1),
        (0.242, 29, -22, 0, -1, -2, 4),
        (0.292, 15, -28, 2, 1, 1, 3),
        (0.366, -4, -38, 3, 1, 0, -1),
        (0.458, -10, -33, 1, 0, -1, -1),
        (0.534, 1, -22, -1, -1, -4, 1),
        (0.59, 2, -22, -1, -2, -4, 1),
    ],
    "card_heavy_predator": [
        (0.025, -13, -32, 2, 0, -4, -5),
        (0.048, -32, -57, 4, -1, -6, -7),
        (0.069, -29, -66, 3, 0, -3, -8),
        (0.093, 9, -59, -3, 1, -6, -5),
        (0.119, 63, -49, -7, -8, -14, -3),
        (0.150, 97, -55, -6, -15, -21, -6),
        (0.181, 110, -70, -4, -17, -24, -13),
        (0.227, 106, -73, -2, -13, -19, -12),
        (0.286, 86, -64, 0, -9, -13, -8),
        (0.403, 57, -48, 2, -4, -10, -5),
        (0.496, 45, -44, 3, -2, -8, -4),
        (0.573, 26, -39, 1, -1, -3, 0),
        (0.682, -8, -27, -2, 1, 3, 2),
        (0.814, -4, -22, -1, -2, -3, -2),
    ],
    "card_combo_skewer": [
        (0.036, -14, -30, 2, 2, 0, -3),
        (0.067, -17, -39, 1, 4, 3, 0),
        (0.103, 9, -36, -4, 0, -1, -1),
        (0.139, 34, -33, -6, -7, -8, -3),
        (0.168, 41, -35, -4, -9, -11, -5),
        (0.217, 35, -36, -2, -6, -9, -4),
        (0.278, 22, -34, 1, -2, -5, -3),
        (0.339, 11, -34, 2, 0, -2, -1),
        (0.385, 7, -36, 2, 0, -3, -2),
        (0.445, 0, -29, -1, 1, -1, 0),
    ],
    "card_combo_return": [
        (0.036, 17, -37, -1, -2, -6, -4),
        (0.069, 25, -40, -4, -5, -9, -5),
        (0.105, 8, -34, -1, -4, -5, -2),
        (0.141, -14, -31, 5, 2, 3, 0),
        (0.174, -21, -35, 6, 6, 9, 3),
        (0.207, -16, -41, 4, 5, 7, 2),
        (0.258, 0, -48, 0, -1, 2, -2),
        (0.313, 12, -50, -2, -5, -5, -5),
        (0.369, 8, -47, 1, -3, -6, -4),
        (0.439, -3, -31, 0, 1, -1, -1),
    ],
    "card_combo_drive": [
        (0.034, -3, -54, 3, -1, -6, -6),
        (0.064, -5, -59, 4, 2, -2, -4),
        (0.095, 34, -51, -5, -1, -5, -3),
        (0.126, 92, -49, -8, -11, -12, -5),
        (0.16, 123, -58, -7, -18, -18, -8),
        (0.191, 135, -62, -5, -19, -20, -9),
        (0.238, 134, -60, -3, -15, -16, -6),
        (0.301, 115, -56, -1, -10, -13, -5),
        (0.371, 80, -51, 2, -6, -9, -5),
        (0.419, 53, -47, 3, -3, -6, -3),
        (0.493, 13, -32, 1, 1, -2, -1),
        (0.551, -4, -23, -1, -1, -3, -2),
    ],
}

# Lead foot start / plant, lift / contact / release / return,
# step height, recovery height and peak heel roll of the trailing leg.
STEPS = (
    (0, 52, 0.044, 0.127, 0.337, 0.513, 12, 11, 6),
    (0, 99, 0.042, 0.122, 0.457, 0.66, 19, 15, 12),
    (0, 19, 0.05, 0.117, 0.382, 0.501, 5, 6, 0),
    (19, 19, 0.0, 0.0, 0.381, 0.51, 0, 9, 0),
    (19, 117, 0.031, 0.131, 0.370, 0.546, 15, 15, 13),
)
STRIKES = (0.18, 0.160, 0.158, 0.158, 0.158)

# Absolute bearings in the rib frame, in degrees. The lead hand carries
# the cuts. Keep the other hand in reverse grip beside the waist instead
# of flipping it in front of the face. On that hand store wrist deflection
# relative to the natural reverse grip, not an independent world bearing.
# Time, lead upper / forearm / blade, near upper / forearm / wrist.
# The reverse blade clears the sash by drawing its elbow back and
# dropping the wrist outside the waist. Keep the lead point diagonal
# after the light flick to avoid the star above it at combat scale.
ARCS = (
    (
        (0.043, -66, -49, 5, -144, -70, 4),
        (0.085, -70, -38, -17, -123, -66, 4),
        (0.118, -61, -24, -26, -127, -74, 4),
        (0.147, -39, 2, -16, -136, -85, 6),
        (0.181, -20, 24, 27, -141, -94, 6),
        (0.212, -14, 34, 50, -148, -100, 6),
        (0.249, -17, 36, 54, -149, -97, 6),
        (0.311, -30, 28, 51, -146, -92, 5),
        (0.399, -34, 21, 44, -138, -79, 3),
        (0.482, -47, -8, 39, -150, -75, 3),
        (0.546, -60, -35, 36, -162, -66, 2),
    ),
    (
        (0.036, -21, 19, 79, -141, -68, 4),
        (0.059, 4, 38, 93, -127, -55, 7),
        (0.084, 10, 42, 99, -122, -54, 7),
        (0.113, 15, 39, 89, -126, -60, 4),
        (0.145, 8, 22, 50, -132, -70, 2),
        (0.181, -9, 4, -6, -136, -73, 1),
        (0.221, -29, -13, -39, -142, -84, 0),
        (0.272, -41, -17, -46, -143, -90, 1),
        (0.382, -55, -29, -25, -136, -73, 5),
        (0.492, -64, -34, -8, -129, -65, 6),
        (0.629, -57, -18, 26, -138, -65, 4),
        (0.782, -55, -35, 40, -151, -61, 0),
    ),
    (
        (0.049, -68, -23, -3, -140, -69, 3),
        (0.09, -62, 7, -11, -131, -59, 5),
        (0.128, -58, 21, 8, -135, -69, 4),
        (0.164, -48, 29, 16, -139, -76, 1),
        (0.204, -46, 26, 14, -144, -80, 0),
        (0.274, -47, 17, 8, -139, -75, 3),
        (0.371, -51, 8, 2, -130, -65, 4),
        (0.447, -57, -17, 19, -141, -65, 3),
    ),
    (
        (0.049, -39, 3, -4, -129, -54, 1),
        (0.09, -29, -9, -22, -134, -57, 0),
        (0.126, -49, -18, -41, -131, -62, 2),
        (0.162, -82, -12, -41, -129, -74, 4),
        (0.196, -90, -7, -30, -137, -80, 5),
        (0.247, -78, 6, -9, -143, -78, 4),
        (0.312, -61, 6, 8, -136, -68, 2),
        (0.374, -53, 1, 14, -131, -60, 0),
        (0.451, -56, -18, 23, -146, -67, 0),
    ),
    (
        (0.043, -73, 2, 8, -129, -55, 2),
        (0.08, -70, 3, 1, -124, -55, 3),
        (0.12, -28, 11, 5, -130, -68, 2),
        (0.157, 5, 19, 18, -136, -81, 0),
        (0.192, 6, 25, 22, -142, -86, 0),
        (0.253, 7, 22, 19, -143, -88, -2),
        (0.312, 2, 15, 13, -141, -81, 0),
        (0.384, -23, -2, 3, -134, -70, 3),
        (0.459, -53, -18, 8, -132, -64, 5),
        (0.543, -65, -42, 32, -147, -65, 1),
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
    # Recover the light cut while lowering the lead forearm. Leave the
    # last 45 ms free of forearm extension during the idle blend.
    fold, rest = (0.475, 0.615) if i == 0 else (end - 0.09, end)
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
            projected = (69 if near else 61) * complex(cos(radians(u)), sin(radians(u)))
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
