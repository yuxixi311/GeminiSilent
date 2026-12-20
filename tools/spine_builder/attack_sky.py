"""Backflip: preserve every grip, time and pose. Only the two inbound orbits change."""

from itertools import pairwise


def sky(rig, channel, signal=None):
    bones = {b["name"]: b for b in rig["bones"]}
    motion = rig["animations"]["card_backflip_star"]["bones"]
    for name, beat, points in [
        (
            "star_orb_left",
            0.386,
            [
                (0.071, -134, 313),
                (0.148, -56, 371),
                (0.206, 48, 371),
                (0.245, 102, 331),
                (0.295, 157, 252),
                (0.328, 128, 208),
                (0.355, 84, 198),
            ],
        ),
        (
            "star_orb_right",
            0.497,
            [
                (0.107, 129, 303),
                (0.191, 153, 338),
                (0.272, 163, 353),
                (0.345, 175, 324),
                (0.387, 174, 269),
                (0.425, 154, 196),
                (0.455, 113, 141),
                (0.478, 65, 127),
            ],
        ),
    ]:
        tracks = motion[name]
        original = tracks["translate"]
        start = original[0]
        at = next(i for i, k in enumerate(original) if k["time"] == beat)
        times = [0.0] + [t for t, x, y in points] + [beat]
        base = bones[name]
        assert base["parent"] == "root"
        positions = (
            [(start["x"], start["y"])]
            + [(3 * x - base["x"], 3 * y - base["y"]) for t, x, y in points]
            + [(original[at]["x"], original[at]["y"])]
        )
        tracks["translate"] = (
            channel(times, positions, "translate")[:-1] + original[at:]
        )


def channel(times, values, typ):
    names = ("value",) if typ == "rotate" else ("x", "y")
    vals = [(v,) if typ == "rotate" else v for v in values]
    assert len(times) == len(vals) and all(b > a for a, b in pairwise(times))
    lines = [
        dict(time=round(t, 5), **{n: round(v, 4) for n, v in zip(names, vs)})
        for t, vs in zip(times, vals)
    ]
    for col in range(len(names)):
        q = [vs[col] for vs in vals]
        d = [(b - a) / (v - u) for a, b, u, v in zip(q, q[1:], times, times[1:])]
        slopes = (
            [0]
            + [0 if a * b <= 0 else (2 * a * b) / (a + b) for a, b in pairwise(d)]
            + [0]
        )
        for i, fr in enumerate(lines[:-1]):
            dt = (times[i + 1] - times[i]) / 3
            fr.setdefault("curve", []).extend(
                round(v, 6)
                for v in (
                    times[i] + dt,
                    q[i] + dt * slopes[i],
                    times[i + 1] - dt,
                    q[i + 1] - dt * slopes[i + 1],
                )
            )
    return lines


if __name__ == "__main__":
    import json
    import sys
    from pathlib import Path

    rig = json.loads(Path(sys.argv[1]).read_text("utf-8-sig"))
    sky(rig, channel)
    Path(sys.argv[2]).write_bytes(
        json.dumps(rig, ensure_ascii=False, separators=(",", ":")).encode()
    )
