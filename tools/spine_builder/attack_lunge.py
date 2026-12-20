"""Draw the Predator backswing from the hips. Keep her expression fixed."""


def drive(b, channel, signal):
    times = [
        0,
        0.087,
        0.112,
        0.140,
        0.16,
        0.185,
        0.217,
        0.244,
        0.277,
        0.31,
        0.39,
        0.51,
        0.96,
    ]
    load = [0, 0, 0.045, 0.42, 0.75, 1, 1, 0.81, 0.55, 0.32, 0.05, 0, 0]

    def turn(name, degrees):
        keys = b[name]["rotate"]
        weights = channel(times, [k * degrees for k in load], "rotate")
        ts = sorted({*[row["time"] for row in keys], *times})
        b[name]["rotate"] = channel(
            ts,
            [
                signal(t, keys, "rotate")[0] + signal(t, weights, "rotate")[0]
                for t in ts
            ],
            "rotate",
        )

    turn("spine_lower", -16)
    turn("neck", 16)
    turn("arm_r_upper", 17)
    # The elbow straightens into the cut. Recover on an outside arc to
    # clear the knee rather than dragging the tip along the star tassel.
    turn("arm_l_forearm", -3)
    turn("hand_l", 24)
    load = [0, 0, 0, 0, 0.07, 0.37, 0.86, 1, 0.58, 0.09, 0, 0, 0]
    turn("arm_l_forearm", 16)
    turn("hand_l", -9)
    turn("ribbon_r_2", -10)
    load = [0, 0, 0.04, 0.39, 0.67, 0.91, 1, 0.91, 0.63, 0.33, 0.04, 0, 0]
    b["arm_l_forearm"]["translate"] = channel(
        times, [(23 * v, -18 * v) for v in load], "translate"
    )


def lunge(rig, channel, signal):
    b = rig["animations"]["card_heavy_predator"]["bones"]
    drive(b, channel, signal)
    panel(rig)
    fold(rig, channel)


# Inverse bind at peak load (185 ms). The hip and ribs articulate across
# the side panel instead of stretching a front-facing strip of abdomen.
POSE = {
    "chest": (0.4132, 0.8986, 346.6256, -0.904, 0.4108, 374.0529),
    "hip": (0.9793, 0.2024, 242.3045, -0.2024, 0.9793, 258.7432),
    "arm_r_upper": (0.7666, 0.6249, 346.5209, -0.6309, 0.7668, 427.0395),
    "leg_l_thigh": (0.9954, 0.0955, 245.6858, -0.0955, 0.9954, 231.2905),
}


def ease(x):
    x = max(0, min(1, x))
    return x * x * (3 - 2 * x)


def pose_vertex(x, y, ids):
    back = ease((950 - x) / 430) * ease((410 - y) / 153)
    skirt = ease((y - 449) / 451)

    X = (
        425
        + 0.249 * (x - 1240)
        - 0.098 * (y - 94)
        + 23 * back
        + skirt * (46 - 0.026 * x)
    )
    Y = (
        409
        - 0.098 * (x - 1240)
        - 0.249 * (y - 94)
        - skirt * (55 - 0.072 * x)
        - 10 * back
    )
    Y -= 13 * ease((y - 532) / 188) * ease((x - 633) / 242)
    # Keep the shoulder blade distinct from the white armband.
    cap = (
        ease((y - 50) / 76)
        * ease((442 - y) / 145)
        * ease((x - 560) / 160)
        * ease((1160 - x) / 140)
    )
    # The new continuous drawing puts the elbow band back and narrows
    # the crown of the shoulder. Follow the full sweep from the collar
    # into the cuff, softening the crease as it turns under the arm.
    Y += (y - 187) * 0.011 * cap
    arc = ease((1160 - x) / 424) * ease((446 - y) / 160)
    Y += (5 + (197 - y) * 0.023) * arc
    band = ease((774 - x) / 377) * arc
    X += 10 * arc + 16 * band
    Y -= (17 + (194 - y) * 0.055) * band
    # The lower frill runs into the side hem on the rear leg.
    X += 4 * ease((y - 370) / 234) * ease((832 - x) / 420)
    # Raise the front edge away from the thigh. At the back the gathered
    # hem sags towards the lining, following the slant of the chain.
    Y -= 67 * ease((y - 375) / 358) * ease((920 - x) / 614)
    Y += 7 * ease((y - 426) / 154) * ease((737 - y) / 161) * ease((x - 650) / 143)
    Y -= 5 * ease((y - 596) / 106) * ease((1082 - x) / 164)
    X -= 8 * ease((x - 1240) / 125) * ease((429 - y) / 132)
    # Carry the panel across the oblique ribs. Hold the collar and
    # belt while the nearer side rolls out of view under the working arm.
    ribs = ease((x - 831) / 440) * ease((y - 163) / 223) * ease((846 - y) / 436)
    X -= 19 * ribs
    X += 4 * ease((x - 1100) / 213) * ease((388 - y) / 175) * ease((y - 142) / 90)
    facing = ease((x - 878) / 243) * ease((1380 - x) / 155) * ease((y - 189) / 183)
    X -= 7 * facing * ease((766 - y) / 345)
    Y -= 3.5 * facing * ease((705 - y) / 274)
    # Foreshorten the star as its plane turns away from the viewer.
    inset = (
        ease((x - 1050) / 133)
        * ease((1535 - x) / 155)
        * ease((y - 194) / 116)
        * ease((577 - y) / 128)
    )
    X += ((1290 - x) * 0.032 - 3) * inset
    Y -= (x - 1270) * 0.044 * inset
    # Unroll the fabric just above the sash without moving its anchors.
    Y += (
        4
        * ease((x - 819) / 150)
        * ease((1315 - x) / 159)
        * ease((y - 348) / 155)
        * ease((596 - y) / 99)
    )
    # The near deltoid comes towards the camera. Keep the clavicle
    # inside the collar and roll the seam under the arm, instead of
    # pitching the head and both wrists with the entire torso.
    top = ease((y - 66) / 84) * ease((454 - y) / 171)
    shoulder = ease((x - 665) / 218) * ease((1198 - x) / 175) * top
    X -= 9 * shoulder
    Y += (5 + 0.025 * (236 - y)) * shoulder
    X += 8 * ease((x - 920) / 225) * ease((515 - y) / 276)
    # The gold side seam sweeps across the ribs. Let the belt turn
    # against it around the pelvis, keeping the waist and skirt anchored.
    side = ease((x - 748) / 190) * ease((1394 - x) / 152)
    rib = side * ease((y - 215) / 168) * ease((603 - y) / 138)
    waist = side * ease((y - 406) / 144) * ease((776 - y) / 149)
    X += rib - 2 * waist
    Y += (4 - 0.026 * (x - 989)) * rib + 0.039 * (x - 1054) * waist
    # Counter the foreshortening of the small chest star and carry the
    # lower corner of the sash away from the chain, opening up the side.
    X += (0.068 * (x - 1316) - 1) * inset
    Y += (4 + 0.042 * (x - 1316)) * inset
    Y += (
        6
        * ease((x - 677) / 225)
        * ease((1290 - x) / 212)
        * ease((y - 325) / 170)
        * ease((765 - y) / 224)
    )
    # Carry the gathered band a little higher at the point of the elbow.
    Y += 2 * ease((840 - x) / 200) * ease((364 - y) / 154)
    # Distribute the compression along the whole side seam. This leaves
    # space between the gold piping and sash at maximum forward rotation.
    Y -= (
        4
        * ease((x - 1050) / 129)
        * ease((1345 - x) / 143)
        * ease((y - 437) / 105)
        * ease((722 - y) / 150)
    )
    # Round the shoulder towards the far elbow. Keep the gem on the
    # same arc as the chest, leaving air between the ribs and thigh.
    arch = ease((x - 540) / 280) * ease((1190 - x) / 256) * ease((550 - y) / 275)
    X -= 8 * arch
    Y += 7 * arch
    bust = ease((x - 909) / 337) * ease((y - 127) / 188) * ease((707 - y) / 246)
    X += (6 + 0.028 * (x - 1186)) * bust
    Y += (10 + 0.016 * (x - 1160)) * bust
    # The axillary piping stays on the rib cage as the near arm rises.
    roll = ease((x - 667) / 209) * ease((1264 - x) / 202)
    roll *= ease((y - 86) / 186) * ease((524 - y) / 185)
    Y -= 7 * roll
    # Flex the back above the belt while keeping the sternum and the
    # clavicle on the same continuous painting as the loaded shoulder.
    spine = ease((x - 535) / 235) * ease((1080 - x) / 256)
    spine *= ease((y - 190) / 185) * ease((644 - y) / 209)
    X -= 12 * spine
    Y += 9 * spine
    # The upper-left corner has no drawing. A wider weight gradient
    # keeps even that unused corner oriented during the turn.
    fade = ease((422 - x) / 220)
    arm = ease((1085 - x) / 460) * ease((468 + 46 * fade - y) / (224 + 109 * fade))
    # Extend the weight ramp into the transparent lower-right margin.
    # A sharp blend in that corner would invert the unused hem.
    corner = ease((x - 1180) / 301)
    hip = ease((y - 270 - 0.38 * (x - 920)) / (457 + 475 * corner)) * (1 - arm)
    thigh = ease((y - 697) / 240) * ease((x - 520) / 415) * 0.52 * hip
    weights = [
        ("chest", 1 - arm - hip),
        ("hip", hip - thigh),
        ("arm_r_upper", arm),
        ("leg_l_thigh", thigh),
    ]
    result = [0]
    for key, weight in weights:
        if weight < 0.000001:
            continue
        a, b, c, d, e, f = POSE[key]
        det = a * e - d * b
        u = ((X - c) * e - (Y - f) * b) / det
        v = ((Y - f) * a - (X - c) * d) / det
        result[0] += 1
        result.extend((ids[key], round(u, 5), round(v, 5), round(weight, 6)))
    return result


def panel(rig):
    from attack_expression import grid

    ids = {b["name"]: i for i, b in enumerate(rig["bones"])}
    skin = rig["skins"][0]["attachments"]
    slots = rig["animations"]["card_heavy_predator"]["slots"]
    for slot, suffix, x0, x1, y0, y1 in [
        ("torso_chest_bodice", "", 15, 36, 0, 11),
        ("arm_r_upper", "_r", 0, 15, 0, 11),
        ("torso_waist_belt", "_belt", 0, 36, 11, 24),
    ]:
        hull, tri, uv = grid(x1 - x0, y1 - y0)
        vertices = []
        tex = []
        for u, v in uv:
            x = (x0 + round(u * (x1 - x0))) / 36
            y = (y0 + round(v * (y1 - y0))) / 24
            tex.extend((round(x, 7), round(y, 7)))
            vertices.extend(pose_vertex(x * 1536, y * 1024, ids))
        name = "turn12_dive" + suffix
        skin[slot][name] = {
            "type": "mesh",
            "path": "turn12_dive",
            "width": 1536,
            "height": 1024,
            "uvs": tex,
            "vertices": vertices,
            "triangles": tri,
            "hull": hull,
        }
        for key in slots[slot]["attachment"]:
            if key["name"] == "turn11_dive" + suffix:
                key["name"] = name


def fold(rig, channel):
    # The outer edge of the upper-arm band shortens in perspective as the
    # forearm folds over it. The white lining stays clear of the opening.
    mesh = rig["skins"][0]["attachments"]["arm_r_upper"]["turn11_coil_r"]
    vs = mesh["vertices"]
    j = 0
    parent = "arm_r_upper"
    pleat = "turn12_pleat"
    bones = rig["bones"]
    table = [k["name"] for k in bones]
    if pleat not in table:
        bones.append({"name": pleat, "parent": parent})
    pleat_id = [k["name"] for k in bones].index(pleat)
    weights = []
    for x, y in zip(mesh["uvs"][::2], mesh["uvs"][1::2]):
        row = []
        count = vs[j]
        j += 1
        a = ease(1 - x / (7 / 24)) * ease((0.62 - y) / 0.19)
        for _ in range(count):
            bn, px, py, m = vs[j : j + 4]
            j += 4
            if bn == table.index(parent) and a > 0:
                share = round(m * a, 6)
                if m > share:
                    row.extend((bn, px, py, round(m - share, 6)))
                if share:
                    row.extend((pleat_id, px, py, share))
            else:
                row.extend((bn, px, py, m))
        weights.extend([len(row) // 4, *row])
    mesh["vertices"] = weights
    b = rig["animations"]["card_combo_drive"]["bones"]
    t = [0, 0.03, 0.055, 0.07, 0.084, 0.098, 0.12, 0.15, 0.61]
    v = [0, 0, 0.65, 1, 1, 0.92, 0.62, 0, 0]
    b[pleat] = {
        "translate": channel(t, [(9 * w, -4 * w) for w in v], "translate"),
        "scale": channel(t, [(1 - 0.075 * w, 1 - 0.37 * w) for w in v], "scale"),
    }
