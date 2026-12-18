"""Predator floor contact and a continuous thigh-to-knee silhouette.

Call plant after the projected costume has been animated and before the
outer hem envelope is baked. Only Predator animates the two helper bones.
"""

import math


def _bend_weights(rig):
    """Leave the leg's IK chain untouched and spread the artwork transversely."""
    bones = rig["bones"]
    ids = {bone["name"]: i for i, bone in enumerate(bones)}
    controls = {"leg_l_thigh": "turn12_femur", "leg_l_shin": "turn12_patella"}
    for parent, name in controls.items():
        bone = {"name": name, "parent": parent}
        if name in ids:
            assert bones[ids[name]] == bone
        else:
            ids[name] = len(bones)
            bones.append(bone)
    copies = {ids[k]: ids[v] for k, v in controls.items()}
    atlas = rig["skins"][0]["attachments"]["leg_l_thigh"]
    main = atlas["turn9_lead"]
    bent = atlas["turn10_lunge"]
    assert main["vertices"] == bent["vertices"]
    # Both UV views share the same seventeen material cross sections.
    rails = (
        0,
        0,
        0.04,
        0.18,
        0.34,
        0.57,
        0.97,
        0.80,
        0.55,
        0.38,
        0.29,
        0.22,
        0.12,
        0.04,
        0,
        0,
        0,
    )
    levels = sorted(set(main["uvs"][1::2]))
    assert len(levels) == len(rails)
    values = dict(zip(levels, rails))
    result = []
    stream = iter(main["vertices"])
    for v in main["uvs"][1::2]:
        entries = []
        for _ in range(next(stream)):
            bone, x, y, weight = (next(stream) for _ in range(4))
            share = round(values[v] * weight, 6) if bone in copies else 0
            if weight > share:
                entries.append((bone, x, y, round(weight - share, 6)))
            if share:
                entries.append((copies[bone], x, y, share))
        result.append(len(entries))
        for item in entries:
            result.extend(item)
    assert next(stream, None) is None
    main["vertices"] = bent["vertices"] = result
    return controls.values()


def plant(rig, channel, signal):
    controls = _bend_weights(rig)
    b = rig["animations"]["card_heavy_predator"]["bones"]
    target = b["ik_foot_l"]
    keys = target["translate"]
    length = keys[-1]["time"]
    # The neutral forward foot sits on a deeper perspective plane. Its
    # loaded position is on the same ground line as the rear toe.
    lift, land, release, home = 0.043, 0.143, 0.310, 0.590
    reach, drop = 305, 33
    times = [item["time"] for item in keys]
    assert all(x in times for x in (lift, land, release, home))
    shifts, rolls, shadows, sizes = [], [], [], []

    def smooth(x):
        return x * x * (3 - 2 * x)

    for t in times:
        step = min(1, max(0, (t - lift) / (land - lift)))
        back = min(1, max(0, (t - release) / (home - release)))
        # Withdraw the foot with the pelvis to avoid locking the knee
        # straight during the first forty milliseconds of recovery.
        back = 1 - (1 - back) ** 1.45
        load = smooth(step) * (1 - smooth(back))
        up, down = math.sin(math.pi * step) ** 2, math.sin(math.pi * back) ** 2
        height = 31 * up + 26 * down
        x = reach * load
        shifts.append((x, height - drop * load))
        rolls.append(7 * up * (1.8 - 2 * step) - 5 * down)
        shadows.append((x, -17 * load))
        softness = min(1, height / 26)
        sizes.append((1 - 0.27 * softness, 1 - 0.51 * softness))
    target["translate"] = channel(times, shifts, "translate")
    target["rotate"] = channel(times, rolls, "rotate")
    b["turn9_contact_l"] = {
        "translate": channel(times, shadows, "translate"),
        "scale": channel(times, sizes, "scale"),
    }
    for name in controls:
        b[name] = {
            "scale": channel(
                [0, 0.056, 0.102, 0.143, 0.184, 0.222, 0.272, 0.325, 0.40, length],
                [(1, x) for x in (1, 1, 1.065, 1.215, 1.25, 1.25, 1.22, 1.12, 1, 1)],
                "scale",
            )
        }
