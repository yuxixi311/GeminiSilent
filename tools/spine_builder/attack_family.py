"""Alternative acting for seven skills that used to share two stock poses.

The director still routes all combat notifications through the original families.
Each row is a change from the fitted parent drawing, not a new rest pose.
"""

from cmath import rect
from copy import deepcopy
from math import radians

# t, forward and upward body travel, pelvis, ribcage, gaze compensation,
# lead shoulder/elbow/wrist, counter shoulder/elbow/wrist, hair drag.
# Knives: release timing and open-palm contacts are inherited from Shiv.
THROWS = {
    # Draw a high arc, then scoop the free hand in for the exchange.
    "dagger_throw": [
        (0.064, -13, 4, 3, 4, -3, 13, 9, 9, 9, -4, 6, -2),
        (0.134, -25, 5, 5, 5, -6, 19, 4, 12, 13, 1, 6, -5),
        (0.193, -10, 13, 0, 4, -4, 16, 1, 9, -3, 5, -4, 2),
        (0.232, 8, -7, -3, 0, 2, 7, -6, -7, -3, -2, -1, 5),
        (0.298, 8, -30, -4, -4, 4, -11, -6, -8, -3, 2, 5, 3),
        (0.395, -14, -17, 3, 2, 1, -5, 11, 12, 7, 12, -7, -4),
        (0.505, -8, -3, 0, 1, 0, 3, 6, 5, 6, 6, -4, -3),
    ],
    # Throw low, then fan the open palm upward. Do not invent a hit count.
    "flechettes": [
        (0.080, 7, -14, -1, -3, 4, -9, 8, -8, 5, 5, -5, 2),
        (0.144, -8, -32, -3, -5, 5, -9, -8, -9, 4, -2, -1, 3),
        (0.184, -24, -39, 2, 0, 2, -16, 1, -10, -9, -2, -6, 6),
        (0.235, -14, -21, 3, 4, -5, 4, 8, 7, -6, 2, -6, 3),
        (0.29, 6, -8, 4, 4, -6, 21, 12, 9, -5, 1, -6, -1),
        (0.352, 9, 3, 1, 2, -3, 12, 4, 3, 0, -4, -1, -6),
        (0.46, 1, -10, -1, 0, 2, 1, -2, -2, 2, -1, 2, -4),
    ],
    # Settle into the rear foot before the level, sustained reach.
    "pinpoint": [
        (0.055, -21, -8, 1, -1, 0, 18, -11, 3, -2, -5, 0, -2),
        (0.102, -32, -8, -2, -2, 1, 28, -7, 8, 2, -9, 2, -3),
        (0.163, -27, -2, -1, -1, 3, 6, -4, -5, 5, 2, 1, 1),
        (0.203, -4, -8, -1, -1, 3, 1, -3, -9, 8, 11, -3, 3),
        (0.249, 16, -22, -2, -1, 3, 4, -1, -5, 11, 14, 2, 6),
        (0.302, 37, -33, -4, -1, 5, 22, 2, 9, 12, 3, -6, 5),
        (0.354, 41, -41, -5, -1, 4, 28, 6, 10, 4, 2, -6, 0),
        (0.44, 24, -28, -2, 0, 3, 16, 4, 6, -3, 1, 2, -3),
    ],
    # A lifted bank and a small second wrist spring, never a second projectile.
    "ricochet": [
        (0.074, -15, 3, -2, 3, 3, -4, 10, 5, 2, -8, 4, -2),
        (0.143, -42, 6, 5, 8, -5, 11, -5, -3, 10, 4, 0, -5),
        (0.19, -65, 14, 7, 9, -8, 10, -8, 8, 3, 1, 2, -6),
        (0.253, -21, -20, -4, -3, 5, -9, -5, -13, 0, 0, -4, -2),
        (0.312, -1, -10, -2, 5, -4, 19, 4, 12, 6, 6, -5, 6),
        (0.376, 4, -27, -3, -4, 3, 7, -3, -6, 3, -6, 4, 4),
        (0.465, -6, -9, 0, 1, 1, 2, 2, 4, 2, -1, 2, -3),
    ],
}

GUARDS = {
    # Catch the guard on the rear wrist, then turn the lead palm over.
    "hand_trick": [
        (0.074, 5, -6, 1, -1, 4, 8, -2, 7, -3, 0, -1, 2),
        (0.17, -6, 15, 3, 2, -6, -4, 4, -11, 1, -9, 0, -1),
        (0.272, -4, 18, 2, 1, -6, 3, 9, -7, -3, -1, 6, -4),
        (0.359, 10, 20, -1, 2, -6, -3, 11, 10, 2, 2, -4, -2),
        (0.442, 14, 13, -2, 1, -3, 7, 18, 15, -5, 1, -6, 3),
        (0.54, 0, -2, 1, 1, 2, 1, 9, -3, -4, -3, -2, 4),
        (0.659, -7, -13, 0, -2, 1, -2, 0, -5, 1, -2, 0, 1),
    ],
    # Sink into the reflection and gather it toward the centre of the chest.
    "mirage": [
        (0.071, -9, -23, -4, -2, 2, -7, -6, -1, -5, -2, 2, -1),
        (0.153, -8, -43, -2, -4, 4, 1, -3, -4, -7, -2, -4, 3),
        (0.229, -15, -44, -2, -4, 6, 2, 0, -7, -2, -7, 2, 6),
        (0.31, -24, -16, 1, 0, 1, 5, 6, 0, -2, -5, 3, 2),
        (0.415, -31, 7, 5, 4, -4, -6, 0, 4, 3, 1, 2, -4),
        (0.514, -25, 17, 4, 5, -5, 1, -4, 6, 9, -6, 3, -6),
        (0.692, -4, -10, -1, -1, 0, 4, 1, 2, 3, -4, -1, -2),
    ],
    # Leave the leading foot planted, let the guard pass across the body.
    "untouchable": [
        (0.074, -14, 7, 3, 3, -2, 4, -4, 5, -2, 0, 0, 0),
        (0.133, -32, 7, 4, 4, -5, -2, -1, 3, -3, 0, 2, -3),
        (0.206, -68, 4, 6, 5, -7, 6, 0, 7, -6, -2, 3, -7),
        (0.295, -71, 9, 5, 8, -9, 7, -2, 3, -3, 1, 4, -5),
        (0.376, -52, 10, 3, 4, -6, 3, -7, 1, 0, 0, 6, 1),
        (0.497, -15, -11, -1, -3, 3, 7, -6, -5, -3, -3, -4, 6),
        (0.618, 4, -9, -2, -1, 2, 4, -1, 0, 0, 2, 1, 3),
    ],
}


def _guard_handoff(bones, forearm, channel, signal):
    """Keep the tucked arm safe if a queued card instantly swaps in guard_r.

    While the fitted sleeve follows turn4_socket_r, the next clip can already
    have selected turn11_guard_r. Its shoulder weights cannot fold through
    the full elbow angle. Distribute that bend to the forearm instead. Move
    the elbow origin by the inverse rotation to preserve the hand and blade.
    """
    upper = bones["arm_r_upper"]["rotate"]
    lower = bones["arm_r_forearm"]["rotate"]
    before = deepcopy(upper)
    for a, b in zip(upper, lower, strict=True):
        if a["time"] != b["time"]:
            raise ValueError("Guard joint keys must coincide")
        for source, target, i in [(a, b, "value")] + (
            [(a["curve"], b["curve"], j) for j in (1, 3)] if "curve" in a else []
        ):
            offset = max(0, source[i] - 48)
            if offset:
                source[i] = 48
                target[i] = round(target[i] + offset, 6)

    arm = complex(forearm["x"], forearm["y"])
    times = sorted({f["time"] for f in upper} | {t / 1000 for t in range(105, 325, 5)})
    points = []
    for t in times:
        (old,) = signal(t, before, "rotate")
        (new,) = signal(t, upper, "rotate")
        offset = arm * (rect(1.0, radians(old - new)) - 1.0)
        points.append((offset.real, offset.imag))
    bones["arm_r_forearm"]["translate"] = channel(times, points, "translate")


def apply(rig, channel, signal):
    animations = rig["animations"]
    # All three variations use the same elbow correction in local space.
    # The source has rotation only. Do not bake the offset a second time.
    source = animations["card_defend"]["bones"]
    if "translate" not in source["arm_r_forearm"]:
        forearm = next(b for b in rig["bones"] if b["name"] == "arm_r_forearm")
        _guard_handoff(source, forearm, channel, signal)
    for family, cards, end in (
        ("card_defend", GUARDS, 0.88),
        ("card_shiv", THROWS, 0.66),
    ):
        for card, beats in cards.items():
            clip = deepcopy(animations[family])
            frame = [(0, *([0] * 12)), *beats, (end, *([0] * 12))]
            (
                times,
                x,
                y,
                hip,
                chest,
                neck,
                lead,
                elbow,
                wrist,
                guard,
                counter,
                heel,
                wind,
            ) = zip(*frame, strict=True)
            bones = clip["bones"]
            for key, delta, factor in (
                ("hip", hip, 1),
                ("chest", chest, 1),
                ("neck", neck, 1),
                ("arm_l_upper", lead, 1),
                ("arm_l_forearm", elbow, 1),
                ("hand_l", wrist, 1),
                ("dagger_l", wrist, 0.80),
                ("arm_r_upper", guard, 1),
                ("arm_r_forearm", counter, 1),
                ("hand_r", heel, 1),
                ("dagger_r", heel, 0.80),
                ("hair_back_root", wind, 0.70),
                ("coat_l_1", wind, -0.85),
                ("coat_r_1", wind, -0.65),
                ("body_root", x, 1),
            ):
                kind = "translate" if key == "body_root" else "rotate"
                original = bones[key][kind]
                correction = channel(
                    times,
                    [
                        (x[i], y[i]) if kind == "translate" else f * factor
                        for i, f in enumerate(delta)
                    ],
                    kind,
                )
                # Preserve all original knots (including exact contact and rest keys).
                knots = sorted(set(times).union(row["time"] for row in original))
                samples = []
                for t in knots:
                    value = [
                        a + b
                        for a, b in zip(
                            signal(t, original, kind),
                            signal(t, correction, kind),
                            strict=True,
                        )
                    ]
                    samples.append(value if kind == "translate" else value[0])
                bones[key][kind] = channel(knots, samples, kind)
            # Keep the shot itself. The moon and speed lines belong to Shiv,
            # and previously covered the free hand of a slower throw.
            if family == "card_shiv":
                for slot in ("vfx_moon_easter", "vfx_back_speedlines", "vfx_streak_01"):
                    clip["slots"][slot]["attachment"] = [{"time": 0.0, "name": None}]
            animations["card_" + card] = clip
