"""Fit the original stocking rim to the three existing left calf views."""

# Offsets are measured in the local shin basis at -20 and +16 units
# transverse to the bone. Only the upper rows differ from the original.
_FIT = {
    "turn9_sock_l": (
        (-8.0, -0.6),
        (-8.4, -1.3),
        (-7.0, -0.4),
        (-2.7, -1.6),
        (-1.0, -0.7),
    ),
    "turn14_sock_l": ((-5.1, 6.8), (-4.3, 6.5), (-2.7, 4.3), (-0.9, 0.5), (0.0, 0.0)),
    "turn14_drive_l": (
        (-15.2, -2.0),
        (-16.9, -2.1),
        (-15.1, -0.2),
        (-5.8, 0.4),
        (-1.7, 0.3),
    ),
}
# Source pixels on leg_l_shin_sock. Exclude the strip of painted skin
# above the gathered purple edge without sacrificing its curved outline.
_RIM = (220.5, 220.5, 223.35, 228.5, 230.65, 231.3, 227.8, 220.5, 220.5)


def _fit(source, offsets):
    uv = list(source["uvs"])
    vertices = list(source["vertices"])
    p = 0
    for j, (u, v) in enumerate(zip(uv[::2], uv[1::2])):
        row = round(v * 16) - 7
        if 0 <= row < len(offsets):
            lo, hi = offsets[row]
            x, y = vertices[p + 2 : p + 4]
            if row == 0:
                rim = _RIM[round(u * 8)]
                uv[j * 2 + 1] = round(rim / 504, 7)
                x += (rim - 220.5) * 0.403
            f = min(1.0, max(0.0, (y + 20.0) / 36.0))
            vertices[p + 2 : p + 4] = [round(x, 5), round(y + lo + f * (hi - lo), 5)]
        p += 1 + 4 * vertices[p]
    return {**source, "vertices": vertices, "uvs": uv}


def sock(rig):
    slot = "leg_l_shin_sock"
    art = rig["skins"][0]["attachments"][slot]
    source = {**art[slot], "triangles": art["turn9_sock_l"]["triangles"], "path": slot}
    for name, offsets in _FIT.items():
        art[name] = _fit(source, offsets)
    views = {
        "turn9_lead": "turn9_sock_l",
        "turn13_lunge": "turn14_sock_l",
        "turn10_lunge": "turn14_drive_l",
    }
    for clip in ("card_heavy_predator", "card_combo_drive"):
        tracks = rig["animations"][clip]["slots"]
        tracks[slot]["attachment"] = [
            {**frame, "name": views[frame["name"]]}
            for frame in tracks["leg_l_thigh"]["attachment"]
        ]
