"""Predator only. Bridge the slit between the rear coat star and its hanging ribbon."""


def stream(rig):
    name = "ribbon_starry_r"
    art = rig["skins"][0]["attachments"][name]
    src = art[name]
    tip = next(i for i, bone in enumerate(rig["bones"]) if bone["name"] == "coat_r_3")

    # Preserve the original two pendants, metal loops and motion below row 6.
    # For the top portion, sample the intact gold-chevron section of the ribbon
    # instead of the notch painted for the resting silhouette.
    coords = [(u, round(10 * v)) for u, v in zip(src["uvs"][::2], src["uvs"][1::2])]
    raw = iter(src["vertices"])
    links = {
        key: [tuple(next(raw) for _ in range(4)) for _ in range(next(raw))]
        for key in coords
    }
    uv, vertices = [], []
    for u, row in coords:
        if row < 6:
            y = (300, 305, 310, 315, 321, 327)[row] / 555
            f = row / 6
            # Stitch to the last coat bone just behind its metal star. The
            # opposite edge uses the original 3 links on the ribbon itself.
            weights = [(tip, 1 + 24 * u, -65 + 67 * u, 1 - f)]
            if row:
                weights.extend((j, x, z, f * w) for j, x, z, w in links[u, 6])
        else:
            y = row / 10
            weights = links[u, row]
        uv.extend((u, round(y, 7)))
        vertices.append(len(weights))
        for bone, x, z, weight in weights:
            vertices.extend((bone, round(x, 6), round(z, 6), round(weight, 7)))
    art["turn14_stream_r"] = {**src, "path": name, "vertices": vertices, "uvs": uv}
    slots = rig["animations"]["card_heavy_predator"]["slots"]
    slots[name] = {
        "attachment": [
            {"time": 0, "name": "turn14_stream_r"},
            {"time": 0.932, "name": name},
        ]
    }
