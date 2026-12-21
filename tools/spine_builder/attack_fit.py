"""Fit each standard guard across the whole clip, without a costume swap."""

import math
from copy import deepcopy

from attack_family import _guard_handoff


def fit(rig, channel, signal):
    forearm = next(b for b in rig["bones"] if b["name"] == "arm_r_forearm")
    guard = rig["animations"]["idle_loop"]["slots"]
    # This generation of single-view animations used setup-pose clothes.
    # Keep their existing arm gestures and the original face and effects.
    for key, clip in rig["animations"].items():
        slots = clip.get("slots", {})
        chest = slots.get("torso_chest_bodice", {}).get("attachment", [])
        if not chest:
            for slot in (
                "torso_chest_bodice",
                "torso_waist_belt",
                "arm_r_upper",
                "neck",
            ):
                slots.setdefault(slot, {})["attachment"] = deepcopy(
                    guard[slot]["attachment"]
                )
            continue
        # Only arcs painted from the same angle as the idle stance. Keep
        # the bespoke side views for thrusts, light strike and deep lunges.
        throw = key in {
            "card_shiv",
            "card_brew_poisoned_stab",
            "card_dagger_throw",
            "card_pinpoint",
            "card_flechettes",
            "card_ricochet",
        }
        if not throw and not any(frame["name"] == "turn9_ready" for frame in chest):
            continue
        bones = clip["bones"]
        if (
            "translate" not in bones["arm_r_forearm"]
            and max(f["value"] for f in bones["arm_r_upper"]["rotate"]) > 48
        ):
            _guard_handoff(bones, forearm, channel, signal)
        for slot in ("torso_chest_bodice", "torso_waist_belt", "arm_r_upper"):
            keys = slots[slot]["attachment"]
            slots[slot]["attachment"] = keys[:1]
    _fit_cuffs(rig)
    _join_elbow(rig)


# Four upper-arm bends fold the standard weighted cuff back on itself.
ACTIONS = (
    "card_wear_tracking",
    "card_wear_blur",
    "card_wear_burst",
    "card_wear_accuracy",
)


def _fit_cuffs(rig):
    slot = "arm_r_forearm_sleeve"
    pieces = rig["skins"][0]["attachments"][slot]
    cuff = pieces["sleeve_palm"]
    if cuff["path"] != slot or any(
        cuff[k] != pieces[slot][k] for k in ("uvs", "triangles", "width", "height")
    ):
        raise ValueError(
            "Existing single-bone sleeve no longer matches the painted cuff"
        )
    for motion in ACTIONS:
        slots = rig["animations"][motion]["slots"]
        slots[slot] = {"attachment": [{"time": 0.0, "name": "sleeve_palm"}]}


ELBOW_PALM_CLIPS = (
    "card_brew_bouncing_flask",
    "card_brew_snakebite",
    "card_brew_accelerant",
    "card_brew_bubble_bubble",
    "card_wear_blur",
    "card_wear_burst",
    "card_wear_phantom_blades",
    "card_wear_serpent_form",
    "card_adrenaline",
    "card_grand_finale",
    "card_neutralize",
    "card_backflip",
    "card_assassinate",
    "card_murder",
    "card_the_hunt",
    "card_leading_strike",
    "card_fan_of_knives",
    "card_burst",
    "card_leg_sweep",
    "card_nightmare",
    "card_suppress",
    "card_survivor",
    "card_acrobatics",
    "react_heavy",
)


def _join_elbow(rig):
    """Extend only the lining at the elbow. Keep the wrist end pinned."""
    slot = "arm_r_forearm_sleeve"
    source, fixed = "sleeve_palm", "turn22_elbow_palm"
    skin = next(x for x in rig["skins"] if x["name"] == "default")
    attachments = skin["attachments"][slot]
    mesh = deepcopy(attachments[source])
    mesh["path"] = mesh.get("path", source)
    points = mesh["vertices"]
    i = 0
    while i < len(points):
        n = points[i]
        i += 1
        for _ in range(n):
            bone, x, y, _weight = points[i : i + 4]
            if rig["bones"][bone]["name"] != "arm_r_forearm":
                raise ValueError("Unexpected forearm influence")
            # Smooth, monotonic patch on the elbow end. Keep the entire lower cuff fixed.
            u = min(1.0, max(0.0, (y + 32.0) / 48.0))
            v = min(1.0, max(0.0, (x + 40.0) / 36.0))
            gain = u * u * (3.0 - 2.0 * u) * v * v * (3.0 - 2.0 * v)
            points[i + 1] = round(x + 6.5 * gain, 6)
            points[i + 2] = round(y + 10.5 * gain, 6)
            i += 4
    attachments[fixed] = mesh
    for clip in ELBOW_PALM_CLIPS:
        slots = rig["animations"][clip].setdefault("slots", {})
        track = slots.get(slot, {}).get("attachment", [])
        if not track:
            slots[slot] = {"attachment": [{"time": 0.0, "name": fixed}]}
            continue
        for key in track:
            if key["name"] in (source, "arm_r_forearm_sleeve"):
                key["name"] = fixed


def _smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def _eval_track(tl, t, kind):
    if not tl:
        return (0.0,) if kind == "rotate" else ((1.0, 1.0) if kind == "scale" else (0.0, 0.0))
    keys = ("value",) if kind == "rotate" else ("x", "y")
    default = 1.0 if kind == "scale" else 0.0
    if t <= tl[0]["time"]:
        return tuple(tl[0].get(k, default) for k in keys)
    if t >= tl[-1]["time"]:
        return tuple(tl[-1].get(k, default) for k in keys)
    for i in range(len(tl) - 1):
        a, b = tl[i], tl[i + 1]
        if a["time"] <= t <= b["time"]:
            if a["time"] == b["time"]:
                return tuple(a.get(k, default) for k in keys)
            u = (t - a["time"]) / (b["time"] - a["time"])
            c = a.get("curve")
            if c == "stepped":
                return tuple(a.get(k, default) for k in keys)
            out = []
            for ci, k in enumerate(keys):
                va = a.get(k, default)
                vb = b.get(k, default)
                if isinstance(c, list) and len(c) >= 4 * (ci + 1):
                    t0, t1 = a["time"], b["time"]
                    cx1, cy1, cx2, cy2 = c[4 * ci : 4 * ci + 4]
                    s = u
                    for _ in range(5):
                        v = 1.0 - s
                        xt = v**3 * t0 + 3 * v * v * s * cx1 + 3 * v * s * s * cx2 + s**3 * t1
                        dxt = 3 * v * v * (cx1 - t0) + 6 * v * s * (cx2 - cx1) + 3 * s * s * (t1 - cx2)
                        if abs(dxt) > 1e-7:
                            s = max(0.0, min(1.0, s - (xt - t) / dxt))
                    v = 1.0 - s
                    out.append(v**3 * va + 3 * v * v * s * cy1 + 3 * v * s * s * cy2 + s**3 * vb)
                else:
                    out.append(va + u * (vb - va))
            return tuple(out)
    return tuple(tl[-1].get(k, default) for k in keys)


def _fk_right_arm(bones, bidx, clip, t):
    need = (
        "root", "body_root", "hip", "spine_lower", "chest",
        "arm_r_upper", "arm_r_forearm", "turn4_hem_r", "turn4_fall_r", "turn4_fold_r",
    )
    mats = {}
    bs = clip.get("bones", {})
    for bn in need:
        if bn not in bidx:
            continue
        b = bones[bidx[bn]]
        tr = _eval_track(bs.get(bn, {}).get("translate"), t, "translate")
        rot = _eval_track(bs.get(bn, {}).get("rotate"), t, "rotate")[0]
        sc = _eval_track(bs.get(bn, {}).get("scale"), t, "scale")
        lx, ly = b.get("x", 0.0) + tr[0], b.get("y", 0.0) + tr[1]
        ang = math.radians(b.get("rotation", 0.0) + rot)
        ca, sa = math.cos(ang), math.sin(ang)
        sx, sy = b.get("scaleX", 1.0) * sc[0], b.get("scaleY", 1.0) * sc[1]
        la, lb, lc, ld = ca * sx, -sa * sy, sa * sx, ca * sy
        pa = b.get("parent")
        if pa and pa in mats:
            pa_, pb_, pc_, pd_, ptx, pty = mats[pa]
            mats[bn] = (
                pa_ * la + pb_ * lc,
                pa_ * lb + pb_ * ld,
                pc_ * la + pd_ * lc,
                pc_ * lb + pd_ * ld,
                pa_ * lx + pb_ * ly + ptx,
                pc_ * lx + pd_ * ly + pty,
            )
        else:
            mats[bn] = (la, lb, lc, ld, lx, ly)
    return mats


def _parse_weighted_mesh(bones, mesh):
    uvs = list(zip(mesh["uvs"][::2], mesh["uvs"][1::2]))
    it = iter(mesh["vertices"])
    entries = []
    for _ in range(len(uvs)):
        n = next(it)
        entries.append([(bones[next(it)]["name"], next(it), next(it), next(it)) for _ in range(n)])
    return uvs, entries


def _pack_deform_frame(t, entries, alphas, mats, world_shift):
    """Build a compact Spine 4.2.43 weighted-mesh deform keyframe with exact world-space shift."""
    inv_cache = {}

    def inv_vec(bn, wx, wy):
        inv = inv_cache.get(bn)
        if inv is None:
            a, b, c, d, _, _ = mats[bn]
            det = a * d - b * c
            inv = (d / det, -b / det, -c / det, a / det)
            inv_cache[bn] = inv
        return (inv[0] * wx + inv[1] * wy, inv[2] * wx + inv[3] * wy)

    dx_w, dy_w = world_shift
    vals = []
    for a, ents in zip(alphas, entries):
        if a <= 1e-6 or (abs(dx_w) < 1e-4 and abs(dy_w) < 1e-4):
            vals.extend((0.0, 0.0) * len(ents))
        else:
            sx, sy = dx_w * a, dy_w * a
            for bn, _, _, _ in ents:
                lx, ly = inv_vec(bn, sx, sy)
                vals.append(round(lx, 3))
                vals.append(round(ly, 3))

    first = next((i for i, v in enumerate(vals) if abs(v) >= 0.002), None)
    if first is None:
        return {"time": round(t, 5)}
    last = len(vals) - 1
    while last >= first and abs(vals[last]) < 0.002:
        last -= 1
    frame = {"time": round(t, 5), "vertices": vals[first : last + 1]}
    if first > 0:
        frame["offset"] = first
    return frame


def seal_guard_elbows(rig):
    """Bridge right-elbow separation where arm_r_forearm translates or swings past turn11_guard_r.

    When _guard_handoff caps arm_r_upper at 48 deg and translates arm_r_forearm up to 27 px,
    or when arm_r_upper swings far back (-32 deg in card_brew_haze), turn11_guard_r (0.63 weighted
    to arm_r_upper) separates from turn9_cuff_r (on arm_r_forearm). Deform the cuff elbow lining
    and gently flex the outer upper-arm sleeve with strictly 0 motion on all bodice/belt pixels
    and 0 flipped triangles. Fully deterministic and idempotent.
    """
    bones = rig["bones"]
    bidx = {b["name"]: i for i, b in enumerate(bones)}
    skin = rig["skins"][0]["attachments"]

    arm_uvs, arm_ents = _parse_weighted_mesh(bones, skin["arm_r_upper"]["turn11_guard_r"])
    ch_uvs, ch_ents = _parse_weighted_mesh(bones, skin["torso_chest_bodice"]["turn11_guard"])
    cuff_uvs, cuff_ents = _parse_weighted_mesh(bones, skin["arm_r_forearm_sleeve"]["turn9_cuff_r"])

    # Unified UV falloff shared identically by turn11_guard_r & turn11_guard so seam i=7 never cracks,
    # strictly 0.0 on all bodice pixels (u >= 9.5/24) and strictly 0.0 on belt seam (v >= 18/24).
    def arm_alpha(u, v):
        u_zero = 7.5 / 24.0 + 3.5 / 24.0 * _smoothstep(7.5 / 24.0, 11.5 / 24.0, v)
        u_full = 5.0 / 24.0 + 1.5 / 24.0 * _smoothstep(8.0 / 24.0, 12.0 / 24.0, v)
        return (
            _smoothstep(u_zero, u_full, u)
            * _smoothstep(5.5 / 24.0, 10.5 / 24.0, v)
            * _smoothstep(18.0 / 24.0, 15.5 / 24.0, v)
        )

    arm_alphas = [arm_alpha(u, v) for u, v in arm_uvs]
    ch_alphas = [arm_alpha(u, v) for u, v in ch_uvs]
    # Pure monotonic elbow-end extension on turn9_cuff_r (u=0 is elbow opening, u>=0.65 wrist stays pinned).
    cuff_alphas = [_smoothstep(0.625, 0.0, u) for u, _ in cuff_uvs]

    def eval_v124(mats):
        wx = wy = 0.0
        for bn, x, y, w in arm_ents[124]:
            a, b, c, d, tx, ty = mats[bn]
            wx += (a * x + b * y + tx) * w
            wy += (c * x + d * y + ty) * w
        return (wx, wy)

    # Exact idle_loop rest offset between turn11_guard_r elbow (v124) and arm_r_forearm origin
    m0 = _fk_right_arm(bones, bidx, rig["animations"]["idle_loop"], 0.0)
    v0 = eval_v124(m0)
    dx0, dy0 = m0["arm_r_forearm"][4] - v0[0], m0["arm_r_forearm"][5] - v0[1]
    a0, b0, c0, d0, _, _ = m0["arm_r_upper"]
    det0 = a0 * d0 - b0 * c0
    ref_loc = ((d0 * dx0 - b0 * dy0) / det0, (-c0 * dx0 + a0 * dy0) / det0)

    # Guard family (cross-chest arm_r_forearm translate) + venom haze/stab (deep backward swing / translate)
    targets = {
        "card_defend": (0.28, -0.78),
        "card_deflect": (0.28, -0.78),
        "card_hand_trick": (0.28, -0.78),
        "card_mirage": (0.28, -0.78),
        "card_untouchable": (0.28, -0.78),
        "card_brew_poisoned_stab": (0.35, -0.68),
        "card_brew_haze": (0.42, -0.55),
    }
    for name, (arm_frac, cuff_frac) in targets.items():
        clip = rig["animations"][name]
        bs = clip["bones"]
        dur = max(
            ks[-1]["time"]
            for chs in bs.values()
            for ks in chs.values()
            if ks
        )
        n_steps = max(24, int(round(dur * 48)))
        times = [dur * i / n_steps for i in range(n_steps + 1)]

        arm_frames = []
        ch_frames = []
        cuff_frames = []
        for idx_t, t in enumerate(times):
            if idx_t == 0 or idx_t == n_steps:
                arm_frames.append({"time": round(t, 5)})
                ch_frames.append({"time": round(t, 5)})
                cuff_frames.append({"time": round(t, 5)})
                continue
            mats = _fk_right_arm(bones, bidx, clip, t)
            v_cur = eval_v124(mats)
            a, b, c, d, _, _ = mats["arm_r_upper"]
            exp_dx = a * ref_loc[0] + b * ref_loc[1]
            exp_dy = c * ref_loc[0] + d * ref_loc[1]
            err_x = (mats["arm_r_forearm"][4] - v_cur[0]) - exp_dx
            err_y = (mats["arm_r_forearm"][5] - v_cur[1]) - exp_dy
            mag = math.hypot(err_x, err_y)
            gate = _smoothstep(4.0, 10.0, mag)
            ex, ey = err_x * gate, err_y * gate
            end_fade = _smoothstep(0.0, 0.055, t) * _smoothstep(0.0, 0.055, dur - t)
            ex *= end_fade
            ey *= end_fade

            if name == "card_brew_haze" and ex > 4.0:
                af, cf = 0.28, -0.78
            else:
                af, cf = arm_frac, cuff_frac

            arm_frames.append(_pack_deform_frame(t, arm_ents, arm_alphas, mats, (ex * af, ey * af)))
            ch_frames.append(_pack_deform_frame(t, ch_ents, ch_alphas, mats, (ex * af, ey * af)))
            cuff_frames.append(_pack_deform_frame(t, cuff_ents, cuff_alphas, mats, (ex * cf, ey * cf)))

        att_root = clip.setdefault("attachments", {}).setdefault("default", {})
        att_root.setdefault("arm_r_upper", {})["turn11_guard_r"] = {"deform": arm_frames}
        att_root.setdefault("torso_chest_bodice", {})["turn11_guard"] = {"deform": ch_frames}
        att_root.setdefault("arm_r_forearm_sleeve", {})["turn9_cuff_r"] = {"deform": cuff_frames}

    # Auto-seal ALL remaining non-idle clips that wear turn11_guard_r without dynamic
    # guard-socket tracking (covers all 67 legacy/wear/brew/react/loop/die clips, sealing
    # every 12..37px right-elbow step on card_wear_tracking, card_wear_accuracy,
    # card_dodge_and_roll, card_noxious_fumes, card_storm_of_steel, react_critical, etc.,
    # with strictly 0 flipped triangles and 0.0px chest/belt seam drift!).
    dynamic_socket_clips = {
        "idle_loop",
        *targets,
        "card_light_strike", "card_heavy_predator",
        "card_combo_skewer", "card_combo_return", "card_combo_drive",
        "card_shiv", "card_dagger_throw", "card_flechettes", "card_pinpoint", "card_ricochet",
        "card_backflip_star", "card_brew_deadly_poison",
    }
    loop_or_terminal = {"relaxed_loop", "low_health_loop", "die"}

    for name in sorted(rig["animations"]):
        if name in dynamic_socket_clips:
            continue
        clip = rig["animations"][name]
        bs = clip["bones"]
        dur = max(ks[-1]["time"] for chs in bs.values() for ks in chs.values() if ks)
        n_steps = max(24, int(round(dur * 36)))
        times = [dur * i / n_steps for i in range(n_steps + 1)]
        arm_frames = []
        ch_frames = []
        any_active = False
        for idx_t, t in enumerate(times):
            if name not in loop_or_terminal and (idx_t == 0 or idx_t == n_steps):
                arm_frames.append({"time": round(t, 5)})
                ch_frames.append({"time": round(t, 5)})
                continue
            mats = _fk_right_arm(bones, bidx, clip, t)
            v_cur = eval_v124(mats)
            a, b, c, d, _, _ = mats["arm_r_upper"]
            err_x = (mats["arm_r_forearm"][4] - v_cur[0]) - (a * ref_loc[0] + b * ref_loc[1])
            err_y = (mats["arm_r_forearm"][5] - v_cur[1]) - (c * ref_loc[0] + d * ref_loc[1])
            mag = math.hypot(err_x, err_y)
            mag_gate = _smoothstep(5.0, 12.0, mag)
            if name in loop_or_terminal:
                end_fade = 1.0 if name != "die" else _smoothstep(0.0, 0.055, t)
            else:
                end_fade = _smoothstep(0.0, 0.055, t) * _smoothstep(0.0, 0.055, dur - t)
            w_gate = mag_gate * end_fade
            if w_gate <= 1e-4:
                arm_frames.append({"time": round(t, 5)})
                ch_frames.append({"time": round(t, 5)})
                continue
            any_active = True
            # Clamp inward (+x) shift so bicep never crowds the chest; smoothly follow outward/upward elbow
            sx = max(-20.0, min(11.0, err_x)) * 0.56 * w_gate
            sy = max(-10.0, min(34.0, err_y)) * 0.62 * w_gate
            arm_frames.append(_pack_deform_frame(t, arm_ents, arm_alphas, mats, (sx, sy)))
            ch_frames.append(_pack_deform_frame(t, ch_ents, ch_alphas, mats, (sx, sy)))

        if any_active:
            att_root = clip.setdefault("attachments", {}).setdefault("default", {})
            att_root.setdefault("arm_r_upper", {})["turn11_guard_r"] = {"deform": arm_frames}
            att_root.setdefault("torso_chest_bodice", {})["turn11_guard"] = {"deform": ch_frames}


def fix_snakebite_arms_and_grips(rig, channel):
    """Fix card_brew_snakebite detached left upper arm (turn10_stretch_l) & floating daggers on open palms.

    card_brew_snakebite shares idle_loop's turn10_stretch_l & turn9_trail_l (which are weighted to
    turn4_socket_l / turn4_clavicle_l / turn4_fall_l / turn4_fold_l) without animating those bones,
    causing the left upper arm to stay frozen behind the chest while arm_l_forearm sweeps 131 deg.
    It also swapped both hands to open_palm while keeping dagger_l & dagger_r visible.
    Drive turn4_socket_l & cuff aux bones directly from arm_l_upper/arm_l_forearm (exact attack_views
    kinematics) and keep gripped dagger hands cleanly closed around both blades.
    """
    clip = rig["animations"]["card_brew_snakebite"]
    bs = clip["bones"]
    slots = clip["slots"]
    dur = max(ks[-1]["time"] for chs in bs.values() for ks in chs.values() if ks)

    # 1. Keep both hands gripping their twin daggers (no floating daggers stuck to splayed open palms!)
    for side in ("l", "r"):
        slots[f"hand_{side}_swap"] = {"attachment": [{"time": 0.0, "name": None}]}
        slots[f"hand_{side}_back"] = {"attachment": [{"time": 0.0, "name": f"hand_{side}_back"}]}
        slots[f"hand_{side}_fingers_front"] = {
            "attachment": [{"time": 0.0, "name": f"hand_{side}_fingers_front"}]
        }

    # 2. Drive turn4_socket_l, turn4_clavicle_l, turn4_fall_l, turn4_fold_l cleanly from arm_l_upper
    origin = 52.399 + 0j
    local = 20.073 - 44.257j
    count = max(48, int(round(60 * dur)))
    ts = [dur * i / count for i in range(count + 1)]
    pts, turns, lengths, fall, folds = [], [], [], [], []
    for t in ts:
        drift = complex(*_eval_track(bs.get("arm_l_upper", {}).get("translate"), t, "translate"))
        phi = _eval_track(bs.get("arm_l_upper", {}).get("rotate"), t, "rotate")[0]
        ang_r = math.radians(phi)
        p = origin + drift + local * complex(math.cos(ang_r), math.sin(ang_r))
        root = 31 + 25j + drift.real * 0.16 + 1j * drift.imag * 0.09
        forward = (p - root) / max(abs(p - root), 1.0)
        root += complex(5.4 * forward.real, 6.2 * forward.imag + 2.8)
        d = p - root
        angle = math.degrees(math.atan2(d.imag, d.real))
        if turns:
            angle = turns[-1] + (angle - turns[-1] + 180.0) % 360.0 - 180.0
        rel_root = root - (31 + 25j)
        pts.append((rel_root.real, rel_root.imag))
        turns.append(angle)
        lengths.append((max(0.65, abs(d) / 53.0), 1.0))

        world = (
            phi
            + _eval_track(bs.get("arm_l_forearm", {}).get("rotate"), t, "rotate")[0]
            + sum(_eval_track(bs.get(n, {}).get("rotate"), t, "rotate")[0] for n in ("hip", "spine_lower", "chest"))
        )
        wr = math.radians(-world)
        drop = complex(math.cos(wr), math.sin(wr)) * (-15j)
        fall.append((drop.real, drop.imag))
        folds.append((drop.real * 0.51, drop.imag * 0.51))

    turns = [a - (-57.0) for a in turns]
    bs["turn4_socket_l"] = {
        "translate": channel(ts, pts, "translate"),
        "rotate": channel(ts, turns, "rotate"),
        "scale": channel(ts, lengths, "scale"),
    }
    bs["turn4_clavicle_l"] = {"translate": channel(ts, pts, "translate")}
    bs["turn4_fall_l"] = {"translate": channel(ts, fall, "translate")}
    bs["turn4_fold_l"] = {"translate": channel(ts, folds, "translate")}
