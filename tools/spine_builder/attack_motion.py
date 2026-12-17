"""Bake the five attacks into the shared rig. No runtime code or gameplay events."""

from copy import deepcopy
from math import cos, pi, radians, sin

# Root travel in the ground plane, then absolute pitch of pelvis, lumbar,
# rib cage and sightline. Explicitly separate the load, transfer and brake.
# A local parent rotation must not rotate the whole body like one board.
WEIGHT = {
    "card_light_strike": [
        (0.036, -22, -32, 4, -1, -7, -5),
        (0.07, -28, -46, 5, 3, -4, -7),
        (0.104, 0, -43, 0, 4, 2, -3),
        (0.137, 41, -35, -6, -5, -9, -3),
        (0.169, 62, -28, -7, -12, -14, -1),
        (0.199, 58, -23, -4, -7, -9, 4),
        (0.24, 37, -19, 2, 2, 2, 7),
        (0.292, 14, -32, 5, 6, 3, 3),
        (0.345, 2, -39, 5, 1, -5, -4),
        (0.413, -16, -33, -1, 2, 5, 1),
        (0.507, -6, -21, -2, -1, 3, 3),
        (0.574, 3, -21, 1, -2, -3, -2),
    ],
    "card_heavy_predator": [
        (0.028, -12, -35, 3, -2, -7, -6),
        (0.064, -37, -68, 6, -2, -10, -11),
        (0.092, -34, -78, 4, 0, -5, -10),
        (0.12, -4, -69, -3, 1, -5, -5),
        (0.151, 65, -57, -6, -9, -20, -2),
        (0.176, 104, -63, -8, -19, -29, -5),
        (0.199, 122, -72, -6, -21, -32, -11),
        (0.234, 125, -77, -4, -17, -30, -12),
        (0.287, 109, -79, -2, -8, -19, -6),
        (0.341, 81, -69, 2, -3, -11, -3),
        (0.415, 50, -46, 4, -1, -11, -6),
        (0.509, 40, -52, 3, -5, -13, -8),
        (0.604, 18, -40, -2, 0, 3, 2),
        (0.712, -10, -27, -2, 2, 7, 3),
        (0.817, -6, -21, 1, -3, -5, -3),
    ],
    "card_combo_skewer": [
        (0.04, -27, -39, 4, 2, -2, -4),
        (0.067, -22, -50, 2, 5, 4, 2),
        (0.095, 12, -46, -5, 0, 2, 1),
        (0.128, 66, -48, -10, -11, -9, -4),
        (0.155, 97, -55, -8, -17, -16, -6),
        (0.197, 95, -56, -4, -9, -12, -2),
        (0.255, 59, -52, 0, -5, -8, -4),
        (0.315, 39, -47, 3, 1, -4, -1),
        (0.369, 26, -49, 4, -2, -6, -3),
        (0.42, 11, -44, 3, -4, -5, -4),
        (0.467, -6, -30, -2, 1, 3, 2),
    ],
    "card_combo_return": [
        (0.03, 14, -50, 5, -4, -9, -5),
        (0.063, 11, -52, 6, 2, -4, -5),
        (0.102, 33, -44, 5, 4, 0, 2),
        (0.129, 62, -36, 1, -1, -3, 5),
        (0.159, 84, -39, -4, -8, -10, 3),
        (0.203, 90, -48, -5, -12, -11, 3),
        (0.253, 65, -48, -1, -6, -5, 3),
        (0.308, 47, -52, 3, -2, -5, -1),
        (0.346, 39, -57, 4, -4, -8, -5),
        (0.369, 29, -57, 3, -4, -8, -6),
        (0.426, 11, -45, -3, -5, -3, -2),
        (0.473, -7, -28, -2, 1, 3, 2),
    ],
    "card_combo_drive": [
        (0.052, 6, -57, 4, -1, -3, -6),
        (0.083, 19, -59, 0, 3, 1, -2),
        (0.11, 64, -49, -8, -7, -9, -2),
        (0.134, 103, -52, -9, -14, -14, -4),
        (0.155, 121, -58, -9, -19, -20, -6),
        (0.185, 129, -62, -6, -20, -21, -9),
        (0.229, 123, -63, -5, -15, -18, -8),
        (0.285, 92, -57, -2, -8, -11, -3),
        (0.352, 53, -51, 1, -5, -10, -4),
        (0.417, 20, -41, 3, -4, -7, -7),
        (0.481, -5, -27, -2, 2, 4, 2),
        (0.539, -4, -22, 1, -3, -1, -2),
    ],
}

# Front X start / plant, step out / touch / withdraw / settle times,
# outward / return lift and rear shoe roll in degrees.
STEPS = (
    (0, 49, 0.041, 0.145, 0.353, 0.533, 16, 14, 7),
    (0, 112, 0.042, 0.156, 0.436, 0.672, 29, 20, 17),
    (0, 64, 0.025, 0.126, 0.374, 0.505, 18, 12, 11),
    (64, 64, 0.0, 0.0, 0.374, 0.512, 0, 12, 10),
    (64, 121, 0.028, 0.131, 0.334, 0.525, 15, 21, 18),
)
STRIKES = (0.18, 0.195, 0.158, 0.158, 0.158)

# Arm bearings relative to the chest, in degrees. Track the shoulder-to-elbow
# and elbow-to-wrist lines separately from each blade. Positive X faces the
# enemy. The backhand carries the second thrust, then turns point-down while
# the other blade passes in front and takes over the final lunge.
# Time, advancing arm (upper, forearm, knife), near arm (upper, forearm, knife).
ARCS = (
    (
        (0.056, -65, -61, -9, -142, -52, -151),
        (0.103, -38, -39, -18, -160, -67, -161),
        (0.142, -19, -3, 7, -179, -85, -170),
        (0.177, 6, 29, 40, -191, -103, -183),
        (0.225, 19, 40, 82, -183, -95, -177),
        (0.272, 14, 35, 93, -172, -76, -164),
        (0.343, 4, 29, 85, -146, -52, -144),
        (0.425, -7, 16, 76, -136, -50, -139),
        (0.536, -40, -22, 55, -170, -52, -153),
    ),
    (
        (0.043, -9, 24, 85, -144, -56, -146),
        (0.088, 11, 41, 103, -121, -43, -135),
        (0.122, 16, 43, 108, -147, -34, -147),
        (0.156, 19, 36, 95, -178, -74, -169),
        (0.185, 7, 20, 51, -193, -121, -188),
        (0.211, -8, 1, 8, -199, -141, -204),
        (0.253, -23, -10, -36, -193, -137, -201),
        (0.306, -33, -23, -51, -179, -102, -182),
        (0.39, -49, -34, -33, -143, -48, -135),
        (0.52, -67, -41, -15, -115, -28, -120),
        (0.64, -61, -41, 21, -149, -42, -156),
        (0.76, -48, -35, 46, -186, -61, -169),
    ),
    (
        (0.05, -63, -69, -6, -129, -50, -143),
        (0.095, -28, -34, -14, -158, -66, -153),
        (0.133, -2, 7, 0, -179, -91, -165),
        (0.162, 11, 22, 13, -188, -105, -178),
        (0.209, 4, 19, 9, -181, -89, -169),
        (0.266, -16, 6, -3, -162, -69, -147),
        (0.316, -28, -3, -1, -156, -52, -129),
        (0.375, -34, -7, 3, -144, -41, -118),
        (0.434, -48, -25, 19, -157, -41, -138),
    ),
    (
        (0.049, -29, -12, -7, -184, -116, -61),
        (0.071, -31, -50, -25, -178, -86, -2),
        (0.093, -41, -68, -42, -113, 13, 2),
        (0.129, -55, -71, -53, -20, 10, 2),
        (0.16, -47, -79, -61, -9, 11, 1),
        (0.174, -41, -73, -55, -10, 13, -2),
        # Retract the near elbow before lowering this blade. Otherwise
        # a fast handoff can sweep the tip across the opposite hilt.
        (0.188, -41, -68, -48, -22, 16, 1),
        (0.222, -38, -71, -45, -99, 14, 0),
        (0.25, -29, -52, -28, -177, -87, -2),
        (0.301, -19, -17, -7, -177, -117, -79),
        (0.378, -18, 5, 10, -165, -57, -140),
        (0.439, -39, -18, 23, -186, -67, -172),
    ),
    (
        (0.048, -32, -5, 22, -166, -50, -143),
        (0.083, -22, -8, 12, -155, -60, -146),
        (0.121, 1, 10, 8, -164, -94, -151),
        (0.159, 16, 22, 24, -181, -130, -162),
        (0.194, 20, 23, 28, -185, -146, -166),
        (0.246, 16, 20, 21, -177, -143, -173),
        (0.294, -1, 6, 12, -162, -118, -178),
        (0.365, -24, -11, 1, -148, -76, -159),
        (0.46, -49, -29, 10, -139, -44, -139),
        (0.539, -60, -47, 40, -169, -53, -156),
    ),
)


def armwork(i, b, write):
    # The painted socket follows 16% of the shoulder's sideways motion,
    # 9% vertically. Solve in chest space so its distance from the elbow
    # stays anatomical. Never stretch either arm or the attached blades.
    arcs = ARCS[i]
    times = [row[0] for row in arcs]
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
            grip = d + (158 if near else -37)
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

    armwork(i, b, write)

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
