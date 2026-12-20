"""A short underhand release for the existing thrown blade family."""

from copy import deepcopy


def throw(rig, channel):
    clips = rig["animations"]
    # Use the fitted hands and sleeve of the light strike. Preserve all
    # original projectile and stage cues, including the shared impact event.
    clip = clips["card_shiv"]
    parent = clips["card_light_strike"]
    for group in ("bones", "slots"):
        motion = deepcopy(parent[group])
        for name, tracks in clip[group].items():
            if name.startswith("vfx_") and name != "vfx_ground_shadow":
                motion[name] = tracks
        clip[group] = motion
    clip["drawOrder"] = deepcopy(parent["drawOrder"])
    b = clip["bones"]
    # The forearm leads. The palm opens at release while the other
    # blade guards the ribs. Leave room for the next real Shiv hook.
    times = [
        0,
        0.053,
        0.097,
        0.134,
        0.164,
        0.184,
        0.207,
        0.236,
        0.29,
        0.342,
        0.414,
        0.54,
        0.66,
    ]
    angles = {
        "hip": [-1.2, 2, 7, -1, -9, -13, -14, -13, -8, -4, -1, -1, -1.2],
        "spine_lower": [-1.2, -2, -2, -5, -4, -6, -7, -6, -3, 0, 1, 0, -1.2],
        "chest": [-1.4, 2, 5, 0, -4, -5, -4, -2, 3, 2, 0, -1, -1.4],
        "neck": [0.8, -1, -3, 1, 6, 10, 11, 9, 4, 1, -1, 0, 0.8],
        "arm_l_upper": [-11, -13, -22, -1, 33, 57, 68, 68, 43, 14, -5, -9, -11],
        "arm_l_forearm": [39, 54, 68, 65, 51, 38, 20, 12, 9, 18, 37, 40, 39],
        "hand_l": [-7, -13, -25, -35, -22, 4, 14, 11, 2, -10, -15, -10, -7],
        "dagger_l": [-6, -11, -17, -36, -62, -99, -90, -10, -7, -5, -6, -6, -6],
        "arm_r_upper": [38, 36, 30, 16, 4, 1, -5, -8, 5, 21, 32, 36, 38],
        "arm_r_forearm": [31, 32, 34, 25, -1, -18, -29, -24, -10, 6, 23, 28, 31],
        "hand_r": [-29, -29, -30, -25, -20, -14, -12, -11, -14, -19, -25, -29, -29],
    }
    for key, values in angles.items():
        b[key]["rotate"] = channel(times, values, "rotate")
    for name, moment in [
        ("dagger_l", "dagger_l"),
        ("hand_l_swap", None),
        ("hand_l_fingers_front", "turn4_palm"),
    ]:
        release = "hand_l_open_palm" if name == "hand_l_swap" else None
        clip["slots"][name]["attachment"] = [
            {"time": t, "name": image}
            for t, image in (
                (0, moment),
                (0.18, release),
                (0.381, moment),
                (0.632, moment),
            )
        ]
