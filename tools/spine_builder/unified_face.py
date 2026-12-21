"""Unify all 87 animations onto one continuous 60-240 FPS System 1 dynamic face & crown.

Eliminates:
  1. Low-FPS bitmap cel-swaps (turn5_focus_*/turn6_link_*/turn8_*) on the 19 core combat clips.
  2. Full-face sticker hard-swaps (face_native_expr expr_01..06) on the 51 older clips.
  3. Cheek overlay flashes (unifies face_micro_base rgba=ffffff00 on all 87 clips).
  4. Hairpin teleports (unifies native hairpin_star_l at (-1, -1) on all 87 clips).
  5. Head-seat & crown/ear/hair/lower-body pops across idle_loop <-> action transitions on all 87 clips.
  6. Harsh/manic expressions, shrunk sanpaku pupils, crashed brows, oversized mouths, and solo far-eye winks.

Runs at the end of build_attack_poses.py and is 100% deterministic & idempotent (--check safe).
"""

from copy import deepcopy
from itertools import pairwise

import attack_expression

# Exact idle_loop t=0 rest pose so entering/exiting ANY clip has 0.0 px facial pop.
IDLE_REST = {
    "eye_r_lid_scale": (1.0, 0.94),
    "eye_l_lid_scale": (1.0, 0.94),
    "eye_r_lid_trans": (0.0, 0.0),
    "eye_l_lid_trans": (0.0, 0.0),
    "eye_r_iris_trans": (1.55, 0.2),
    "eye_l_iris_trans": (0.75, 0.2),
    "eye_r_iris_scale": (1.0, 1.0),
    "eye_l_iris_scale": (1.0, 1.0),
    "brow_r_trans": (-0.2, 1.0),
    "brow_l_trans": (0.2, 0.85),
    "brow_r_rot": 3.5,
    "brow_l_rot": -3.0,
    "mouth_trans": (0.0, 0.45),
    "mouth_rot": 2.4,
    "mouth_scale": (0.96, 0.95),
}

# Strict anime aesthetic bounds across ALL 87 animations:
# - Irises never clip sclera edge and never shrink into harsh sanpaku pinpoints (>= 0.93).
# - Open eyelids stay within natural socket height (<= 1.02) for zero bug-eyed staring.
# - Brows keep clean forehead/lash spacing (never crash onto eyelashes or over-tilt).
IRIS_BOUNDS = {
    "eye_r_iris": (-0.4, 3.6, -1.2, 1.8),
    "eye_l_iris": (-0.6, 2.9, -1.2, 1.6),
}
IRIS_SCALE_BOUNDS = (0.93, 1.03)
OPEN_LID_BOUNDS = (0.72, 1.02)
BROW_TENSION_BOUNDS = (-0.40, 0.56)
BROW_Y_BOUNDS = (-1.15, 2.55)
BROW_X_BOUNDS = (-1.65, 1.65)
BROW_ROT_BOUNDS = (-6.2, 6.2)

# Crown & head seat matching idle_loop identically on all 87 animations.
CROWN_SLOTS = {
    "ear_cat_r": "turn7_ear",
    "ear_cat_l": "turn7_far",
    "hair_bun_r": "turn7_knot",
    "ahoge": "turn7_curl",
    "hair_back_main": "turn7_mane",
    "hair_back_lower_l": None,
    "hair_side_lock_near": "turn4_wave",
    "hair_side_lock_far": "turn4_nape",
}

# Lower-body & tail continuous meshes matching idle_loop (eliminates marionette knee hinge
# & frame-0 lower-body attachment swaps across all 66 older animations; 0 flipped tris 0..115 deg).
LOWER_BODY_SLOTS = {
    "leg_r_thigh": "turn9_support",
    "leg_l_thigh": "turn9_lead",
    "leg_r_shin_sock": "turn9_sock_r",
    "leg_l_shin_sock": "turn9_sock_l",
    "pelvis_skirt_ruffle": "turn9_frill",
    "skirt_front_apron": "turn4_pleat",
    "tail_cat_full": "turn7_tail",
}

CROWN_SEATS = {
    "head": (-14, 9),
    "hair_side_lock_near_1": (-1, 16),
    "hairpin_star_l": (-1, -1),
    "earring_star_l": (15, 6),
    "hair_bun_r": (1, 1),
    "hair_back_root": (2, 0),
}

# Deterministic cue table extracted verbatim from v1.0.8 for all 51 native_expr animations.
# Keeps build_attack_poses.py 100% idempotent even after face_native_expr is cleared.
NATIVE_EXPR_CUES = {
    "attack": (0.78, [(0.0, None), (0.12, "expr_03_attack_fierce"), (0.64, None)]),
    "card_abrasive": (1.35, [(0.0, "expr_03_attack_fierce"), (0.54, "expr_04_cast_smug"), (1.23, None)]),
    "card_adrenaline": (1.35, [(0.0, "expr_04_cast_smug"), (1.23, None)]),
    "card_after_image": (1.02, [(0.0, "expr_01_default_predator")]),
    "card_assassinate": (1.35, [(0.0, "expr_06_low_hp_defiant"), (0.54, "expr_03_attack_fierce"), (1.23, None)]),
    "card_blade_dance": (1.16, [(0.0, "expr_01_default_predator")]),
    "card_blade_of_ink": (1.45, [(0.0, "expr_04_cast_smug"), (0.58, "expr_03_attack_fierce"), (1.33, None)]),
    "card_bullet_time": (1.65, [(0.0, "expr_02_blink"), (0.66, "expr_04_cast_smug"), (1.53, None)]),
    "card_burst": (1.50, [(0.0, "expr_04_cast_smug"), (1.38, None)]),
    "card_cloak_and_dagger": (1.50, [(0.0, "expr_02_blink"), (0.42, "expr_04_cast_smug"), (1.36, None)]),
    "card_corrosive_wave": (1.45, [(0.0, "expr_04_cast_smug"), (1.33, None)]),
    "card_deadly_poison": (0.94, [(0.0, None), (0.10, "expr_04_cast_smug"), (0.80, None)]),
    "card_dodge_and_roll": (1.30, [(0.0, "expr_04_cast_smug"), (1.18, None)]),
    "card_envenom": (1.40, [(0.0, "expr_04_cast_smug"), (1.28, None)]),
    "card_fan_of_knives": (1.60, [(0.0, "expr_04_cast_smug"), (0.64, "expr_03_attack_fierce"), (1.48, None)]),
    "card_flanking": (1.30, [(0.0, "expr_04_cast_smug"), (0.52, "expr_03_attack_fierce"), (1.18, None)]),
    "card_footwork": (1.30, [(0.0, "expr_04_cast_smug"), (1.18, None)]),
    "card_grand_finale": (2.35, [(0.0, "expr_04_cast_smug"), (0.48, "expr_03_attack_fierce"), (1.02, "expr_04_cast_smug"), (2.16, None)]),
    "card_hidden_daggers": (1.25, [(0.0, "expr_04_cast_smug"), (1.13, None)]),
    "card_infinite_blades": (1.40, [(0.0, "expr_04_cast_smug"), (1.28, None)]),
    "card_knife_trap": (1.50, [(0.0, "expr_04_cast_smug"), (0.60, "expr_03_attack_fierce"), (1.38, None)]),
    "card_leading_strike": (1.25, [(0.0, "expr_03_attack_fierce"), (1.13, None)]),
    "card_leg_sweep": (1.35, [(0.0, "expr_03_attack_fierce"), (1.23, None)]),
    "card_malaise": (1.45, [(0.0, "expr_06_low_hp_defiant"), (0.58, "expr_04_cast_smug"), (1.33, None)]),
    "card_master_planner": (1.30, [(0.0, "expr_04_cast_smug"), (1.18, None)]),
    "card_murder": (1.60, [(0.0, "expr_06_low_hp_defiant"), (1.48, None)]),
    "card_neutralize": (0.72, [(0.0, None), (0.10, "expr_03_attack_fierce"), (0.60, None)]),
    "card_nightmare": (1.65, [(0.0, "expr_06_low_hp_defiant"), (0.66, "expr_04_cast_smug"), (1.53, None)]),
    "card_noxious_fumes": (1.45, [(0.0, "expr_04_cast_smug"), (1.32, None)]),
    "card_outbreak": (1.60, [(0.0, "expr_04_cast_smug"), (0.64, "expr_03_attack_fierce"), (1.48, None)]),
    "card_prepared": (1.20, [(0.0, "expr_04_cast_smug"), (1.08, None)]),
    "card_serpent_form": (1.65, [(0.0, "expr_04_cast_smug"), (0.44, "expr_03_attack_fierce"), (0.92, "expr_04_cast_smug"), (1.50, None)]),
    "card_shadow_step": (1.40, [(0.0, "expr_02_blink"), (0.56, "expr_04_cast_smug"), (1.28, None)]),
    "card_shadowmeld": (1.40, [(0.0, "expr_02_blink"), (0.56, "expr_04_cast_smug"), (1.28, None)]),
    "card_sneaky": (1.25, [(0.0, "expr_04_cast_smug"), (1.13, None)]),
    "card_storm_of_steel": (1.55, [(0.0, "expr_04_cast_smug"), (0.62, "expr_03_attack_fierce"), (1.43, None)]),
    "card_strike": (0.76, [(0.0, None), (0.10, "expr_03_attack_fierce"), (0.62, None)]),
    "card_suppress": (1.45, [(0.0, "expr_03_attack_fierce"), (1.33, None)]),
    "card_survivor": (0.94, [(0.04, "expr_05_hurt_wince"), (0.80, None)]),
    "card_the_hunt": (1.50, [(0.0, "expr_06_low_hp_defiant"), (0.60, "expr_03_attack_fierce"), (1.38, None)]),
    "card_tools_of_the_trade": (1.35, [(0.0, "expr_04_cast_smug"), (1.23, None)]),
    "card_tracking": (1.25, [(0.0, "expr_03_attack_fierce"), (1.13, None)]),
    "card_well_laid_plans": (1.45, [(0.0, "expr_04_cast_smug"), (1.33, None)]),
    "card_wraith_form": (1.60, [(0.0, "expr_02_blink"), (0.56, "expr_04_cast_smug"), (1.46, None)]),
    "cast": (0.88, [(0.0, None), (0.12, "expr_04_cast_smug"), (0.76, None)]),
    "die": (1.25, [(0.0, "expr_05_hurt_wince"), (0.46, "expr_06_low_hp_defiant")]),
    "hurt": (0.58, [(0.0, "expr_05_hurt_wince"), (0.48, None)]),
    "low_health_loop": (1.50, [(0.0, "expr_06_low_hp_defiant")]),
    "react_critical": (1.20, [(0.0, "expr_05_hurt_wince"), (0.39, "expr_06_low_hp_defiant"), (1.12, None)]),
    "react_heavy": (0.90, [(0.0, "expr_05_hurt_wince"), (0.48, "expr_06_low_hp_defiant"), (0.80, None)]),
    "react_hit": (0.48, [(0.0, "expr_05_hurt_wince"), (0.225, None), (0.36, None)]),
}

# Personality sub-flavors so Silent's skill & power cards feel richly distinct and genuinely cute/cool:
SMUG_WINK_CLIPS = {
    "card_adrenaline",
    "card_burst",
    "card_prepared",
    "card_sneaky",
    "card_hidden_daggers",
    "card_grand_finale",
    "cast",
}
STRATEGIST_CLIPS = {
    "card_master_planner",
    "card_well_laid_plans",
    "card_tools_of_the_trade",
    "card_footwork",
    "card_cloak_and_dagger",
    "card_shadow_step",
    "card_shadowmeld",
}
ALCHEMIST_CLIPS = {
    "card_envenom",
    "card_noxious_fumes",
    "card_corrosive_wave",
    "card_deadly_poison",
}
EXHILARATED_CLIPS = {
    "card_dodge_and_roll",
    "card_infinite_blades",
}
# Joyful theatrical climax clips (happy raised brows + petite laugh, NEVER angry V-brow + laugh!)
JOYFUL_CLIMAX_CLIPS = {
    "card_grand_finale",
}
# Brief physical strain clips that legitimately use petite sympathetic action_teeth during hit recoil
PAIN_RECOIL_CLIPS = {
    "hurt",
    "react_hit",
    "react_heavy",
    "react_critical",
}

# System 1 clips authored natively in the base rig (preserved, clamped to safe aesthetic bounds, & polished).
SYS1_NATIVE_CLIPS = (
    "card_acrobatics",
    "card_backflip",
    "card_brew_accelerant",
    "card_brew_bouncing_flask",
    "card_brew_bubble_bubble",
    "card_brew_snakebite",
    "card_wear_accuracy",
    "card_wear_blur",
    "card_wear_burst",
    "card_wear_phantom_blades",
    "card_wear_serpent_form",
    "card_wear_tracking",
    "card_wear_well_laid_plans",
    "react_guard",
    "relaxed_loop",
    "shiv",
)

# Trim overly long legacy closed-eye windows & eliminate lopsided far-eye-only winks (card_wear_accuracy).
SYS1_CLOSED_WINDOW_OVERRIDES = {
    "card_acrobatics": {"r": [(0.18, 0.42)], "l": []},
    "card_wear_blur": {"r": [(0.18, 0.42)], "l": [(0.18, 0.42)]},
    "card_wear_accuracy": {"r": [], "l": []},
    "relaxed_loop": {"r": [(1.08, 1.44), (2.65, 2.75)], "l": [(2.65, 2.75)]},
}


def _clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def _anim_length(clip):
    mx = 0.0
    for grp in ("bones", "slots"):
        for chs in clip.get(grp, {}).values():
            for ks in chs.values():
                for k in ks:
                    t = k.get("time", 0.0)
                    if t > mx:
                        mx = t
    return round(mx, 5)


def _swap(slots, name, *keys):
    slots[name] = {"attachment": [{"time": round(t, 5), "name": art} for t, art in keys]}


def _dedup_channel(times, values, typ, channel):
    """Merge any keys closer than 0.002s (keeping the later/more specific value) and emit channel."""
    pairs = sorted(zip(times, values), key=lambda p: p[0])
    merged_t = []
    merged_v = []
    for t, v in pairs:
        t = round(t, 5)
        if merged_t and t - merged_t[-1] < 0.002:
            merged_v[-1] = v
        else:
            merged_t.append(t)
            merged_v.append(v)
    return channel(merged_t, merged_v, typ)


def _mouth_at(mouth_swaps, t):
    cur = mouth_swaps[0][1]
    for mt, art in mouth_swaps:
        if mt <= t + 1e-5:
            cur = art
        else:
            break
    return cur


def _set_common_head_and_crown(clip, length, idle_draw_order, channel, unify_crown=True):
    """Unify face base, alpha-0 micro marker, clean bangs, hairpin seat, and crown across all 87 clips."""
    slots = clip.setdefault("slots", {})
    bones = clip.setdefault("bones", {})

    slots["head_face_base"] = {"attachment": [{"time": 0, "name": "head_face_base"}]}
    slots["face_micro_base"] = {
        "attachment": [{"time": 0, "name": "face_micro_base"}],
        "rgba": [{"time": 0, "color": "ffffff00"}],
    }
    slots["face_native_expr"] = {"attachment": [{"time": 0, "name": None}]}
    slots["hair_bangs_front"] = {"attachment": [{"time": 0, "name": "hair_bangs_front"}]}
    slots["hairpin_star_l"] = {"attachment": [{"time": 0, "name": "hairpin_star_l"}]}
    bones.setdefault("hairpin_star_l", {})["translate"] = channel(
        [0, length], [CROWN_SEATS["hairpin_star_l"], CROWN_SEATS["hairpin_star_l"]], "translate"
    )

    if unify_crown:
        for slot, art in CROWN_SLOTS.items():
            slots[slot] = {"attachment": [{"time": 0, "name": art}]}
        for slot, art in LOWER_BODY_SLOTS.items():
            if slot not in slots:
                slots[slot] = {"attachment": [{"time": 0, "name": art}]}
        for bone, pos in CROWN_SEATS.items():
            if bone == "hairpin_star_l":
                continue
            b = bones.setdefault(bone, {})
            if "translate" not in b:
                b["translate"] = channel([0, length], [pos, pos], "translate")
        if "drawOrder" not in clip:
            clip["drawOrder"] = deepcopy(idle_draw_order)


def _set_eye_slots(slots, closed_windows_r=(), closed_windows_l=(), length=None):
    """Emit eye slot timelines with deformable action_eye_*_lash_open and smooth slit alpha crossfades."""
    for side, windows in (("r", closed_windows_r), ("l", closed_windows_l)):
        for part, art in (
            ("white", f"eye_{side}_white"),
            ("clip", f"eye_{side}_clip"),
            ("iris", f"eye_{side}_iris"),
            ("lash_open", f"action_eye_{side}_lash_open"),
        ):
            keys = [(0.0, art)]
            for t0, t1 in windows:
                if t0 <= 0.001:
                    keys = [(0.0, None)]
                else:
                    keys.append((t0, None))
                if t1 is not None:
                    keys.append((t1, art))
            _swap(slots, f"eye_{side}_{part}", *keys)
            # Soft 24ms alpha veil right inside the 0.05 slit so sclera/iris never flash in/out in 1 frame
            if windows and part in ("white", "iris"):
                rgba = [(0.0, "ffffffff")]
                for t0, t1 in windows:
                    if t0 > 0.020:
                        rgba.append((max(0.004, t0 - 0.012), "ffffffff"))
                        rgba.append((max(0.006, t0 - 0.002), "ffffff00"))
                    else:
                        rgba = [(0.0, "ffffff00")]
                    if t1 is not None:
                        rgba.append((t1, "ffffff00"))
                        t_hi = min(length - 0.004, t1 + 0.018) if length else t1 + 0.018
                        if t_hi > t1 + 0.004:
                            rgba.append((t_hi, "ffffffff"))
                # Dedup strictly ascending times
                dedup_rgba = []
                for rt, rc in sorted(rgba, key=lambda p: p[0]):
                    rt = round(rt, 5)
                    if dedup_rgba and rt - dedup_rgba[-1]["time"] < 0.002:
                        dedup_rgba[-1]["color"] = rc
                    else:
                        dedup_rgba.append({"time": rt, "color": rc})
                slots[f"eye_{side}_{part}"]["rgba"] = dedup_rgba
        ckeys = [(0.0, None)]
        for t0, t1 in windows:
            if t0 <= 0.001:
                ckeys = [(0.0, f"eye_{side}_lid_closed")]
            else:
                ckeys.append((t0, f"eye_{side}_lid_closed"))
            if t1 is not None:
                ckeys.append((t1, None))
        _swap(slots, f"eye_{side}_lid_closed", *ckeys)
    _swap(slots, "brow_r", (0.0, "action_brow_r"))
    _swap(slots, "brow_l", (0.0, "action_brow_l"))


def _compose_lid_with_windows(base_times, base_lids, closed_windows, length, channel):
    """Build silky 60-240 FPS full-closure (sy=0.05 slit) close/open lid curves around every blink/wink."""
    pts = [(t, _clamp(v, *OPEN_LID_BOUNDS)) for t, v in zip(base_times, base_lids)]

    def sample_base(t):
        if t <= pts[0][0]:
            return pts[0][1]
        if t >= pts[-1][0]:
            return pts[-1][1]
        for (t0, v0), (t1, v1) in pairwise(pts):
            if t0 <= t <= t1:
                u = (t - t0) / max(1e-6, t1 - t0)
                return v0 + (v1 - v0) * u
        return pts[-1][1]

    filtered = []
    for t, v in pts:
        blocked = False
        for c0, c1 in closed_windows:
            end_c = length if c1 is None else c1
            lo = max(0.004, c0 - 0.070)
            hi = min(length - 0.004, end_c + 0.115)
            if lo < t < hi and t > 0.0 and t < length:
                blocked = True
                break
        if not blocked:
            filtered.append((t, v))

    for c0, c1 in closed_windows:
        # Smooth 65ms multi-frame lid lowering all the way to a 0.05 razor slit before lid_closed appears
        pre_start = max(0.004, c0 - 0.068)
        pre_mid = max(0.006, c0 - 0.032)
        if c0 > 0.015:
            filtered.append((pre_start, sample_base(pre_start)))
            if c0 - pre_start >= 0.040:
                filtered.append((pre_mid, 0.44))
            filtered.append((c0 - 0.003, 0.05))
        filtered.append((c0, 0.05))
        if c1 is not None and c1 < length - 0.01:
            # Smooth 105ms multi-frame opening from 0.05 slit -> 0.46 -> target (zero 1-frame eyeball pop!)
            filtered.append((c1, 0.05))
            post_mid = min(length - 0.008, c1 + 0.044)
            post_end = min(length - 0.005, c1 + 0.105)
            target = sample_base(post_end)
            if post_end - c1 >= 0.060:
                filtered.append((post_mid, round(target * 0.48, 4)))
            filtered.append((post_end, target))
        else:
            filtered.append((length, 0.05))

    ts = [p[0] for p in filtered]
    lids = [_clamp(p[1], 0.05, OPEN_LID_BOUNDS[1]) for p in filtered]
    scale_vals = [(round(1.0 + (lid - 0.94) * 0.14, 4), round(lid, 4)) for lid in lids]
    # Sub-pixel vertical anchor so the closing upper lash meets eye_*_lid_closed dead-center
    trans_vals = [(0.0, round((0.94 - lid) * 2.0, 4)) for lid in lids]
    return (
        _dedup_channel(ts, scale_vals, "scale", channel),
        _dedup_channel(ts, trans_vals, "translate", channel),
    )


def _apply_face_beats(
    clip,
    length,
    rows,
    channel,
    *,
    mouth_swaps=None,
    wink_r=(),
    wink_l=(),
    jaw_depth=1.0,
    start_rest=True,
    end_rest=True,
    idle_draw_order=None,
    unify_crown=True,
):
    """Write complete continuous 60-240 FPS System 1 facial bone + slot tracks with strict anime proportions."""
    _set_common_head_and_crown(clip, length, idle_draw_order, channel, unify_crown=unify_crown)
    slots = clip["slots"]
    b = clip["bones"]

    _set_eye_slots(slots, closed_windows_r=wink_r, closed_windows_l=wink_l, length=length)
    if not mouth_swaps:
        mouth_swaps = [(0.0, "action_smile")]
    _swap(slots, "mouth_rig", *mouth_swaps)

    rest_row = (0.94, 0.94, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    full = list(rows)
    if start_rest:
        if not full or full[0][0] > 0.002:
            full.insert(0, (0.0, *rest_row))
        else:
            full[0] = (0.0, *rest_row)
    if end_rest:
        if full[-1][0] < length - 0.002:
            full.append((length, *rest_row))
        else:
            full[-1] = (length, *rest_row)

    # Enforce strict anime aesthetic guardrails on every beat row:
    # (t, lid_r, lid_l, iris_s, gaze_x, gaze_y, brow_tension, smile_curl, jaw_open, asym_brow)
    sanitized = []
    for r in full:
        t = r[0]
        lid_r = _clamp(r[1], *OPEN_LID_BOUNDS)
        lid_l = _clamp(r[2], *OPEN_LID_BOUNDS)
        iris_s = _clamp(r[3], *IRIS_SCALE_BOUNDS)
        gx, gy = r[4], r[5]
        brow = _clamp(r[6], *BROW_TENSION_BOUNDS)
        smile = _clamp(r[7], -0.45, 0.95)
        jaw = _clamp(r[8], 0.0, 1.0)
        asym = _clamp(r[9], -0.35, 0.45)
        # Never pair harsh angry V-brows with open laugh
        if _mouth_at(mouth_swaps, t) == "action_laugh" and brow > 0.16:
            brow = 0.16
        sanitized.append((t, lid_r, lid_l, iris_s, gx, gy, brow, smile, jaw, asym))
    full = sanitized
    times = [r[0] for r in full]

    # Eyelids (with 3-stage smooth close/open ramps around winks/blinks/winces)
    lid_r_sc, lid_r_tr = _compose_lid_with_windows(times, [r[1] for r in full], wink_r, length, channel)
    lid_l_sc, lid_l_tr = _compose_lid_with_windows(times, [r[2] for r in full], wink_l, length, channel)
    b["eye_r_lid"] = {"scale": lid_r_sc, "translate": lid_r_tr}
    b["eye_l_lid"] = {"scale": lid_l_sc, "translate": lid_l_tr}

    # Irises (anchored to IDLE_REST, strictly lustrous >= 0.93 & clamped inside sclera)
    rx0, ry0 = IDLE_REST["eye_r_iris_trans"]
    lx0, ly0 = IDLE_REST["eye_l_iris_trans"]
    rxlo, rxhi, rylo, ryhi = IRIS_BOUNDS["eye_r_iris"]
    lxlo, lxhi, lylo, lyhi = IRIS_BOUNDS["eye_l_iris"]
    b["eye_r_iris"] = {
        "scale": _dedup_channel(times, [(r[3], r[3] * 0.55 + 0.45) for r in full], "scale", channel),
        "translate": _dedup_channel(
            times,
            [
                (
                    _clamp(rx0 + r[4] * 0.85, rxlo, rxhi),
                    _clamp(ry0 + r[5] * 0.80 + (r[1] - 0.94) * 2.0, rylo, ryhi),
                )
                for r in full
            ],
            "translate",
            channel,
        ),
    }
    b["eye_l_iris"] = {
        "scale": _dedup_channel(times, [(r[3], r[3] * 0.55 + 0.45) for r in full], "scale", channel),
        "translate": _dedup_channel(
            times,
            [
                (
                    _clamp(lx0 + r[4] * 0.55, lxlo, lxhi),
                    _clamp(ly0 + r[5] * 0.72 + (r[2] - 0.94) * 2.0, lylo, lyhi),
                )
                for r in full
            ],
            "translate",
            channel,
        ),
    }

    # Brows & deformable brow/lash accent bones (clean graceful gap above upper lashes!)
    brx0, bry0 = IDLE_REST["brow_r_trans"]
    blx0, bly0 = IDLE_REST["brow_l_trans"]
    brr0 = IDLE_REST["brow_r_rot"]
    blr0 = IDLE_REST["brow_l_rot"]

    b["brow_r"] = {
        "rotate": _dedup_channel(
            times,
            [_clamp(brr0 - r[6] * 5.2 + r[9] * 2.4, *BROW_ROT_BOUNDS) for r in full],
            "rotate",
            channel,
        ),
        "translate": _dedup_channel(
            times,
            [
                (
                    _clamp(brx0 + r[6] * 0.50, *BROW_X_BOUNDS),
                    _clamp(bry0 - r[6] * 1.85 + (r[1] - 0.94) * 2.2 + r[9] * 0.95, *BROW_Y_BOUNDS),
                )
                for r in full
            ],
            "translate",
            channel,
        ),
    }
    b["brow_l"] = {
        "rotate": _dedup_channel(
            times,
            [_clamp(blr0 + r[6] * 5.0 + r[9] * 1.6, *BROW_ROT_BOUNDS) for r in full],
            "rotate",
            channel,
        ),
        "translate": _dedup_channel(
            times,
            [
                (
                    _clamp(blx0 - r[6] * 0.45, *BROW_X_BOUNDS),
                    _clamp(bly0 - r[6] * 1.65 + (r[2] - 0.94) * 2.2 - r[9] * 0.55, *BROW_Y_BOUNDS),
                )
                for r in full
            ],
            "translate",
            channel,
        ),
    }
    b["action_brow_r"] = {
        "translate": _dedup_channel(
            times, [(r[6] * 0.55, -r[6] * 1.35 + r[9] * 0.35) for r in full], "translate", channel
        )
    }
    b["action_brow_l"] = {
        "translate": _dedup_channel(
            times, [(-r[6] * 0.50, -r[6] * 1.25 - r[9] * 0.25) for r in full], "translate", channel
        )
    }
    b["action_lash_r"] = {
        "translate": _dedup_channel(
            times, [(-r[6] * 0.30, r[6] * 1.30) for r in full], "translate", channel
        )
    }
    b["action_lash_l"] = {
        "translate": _dedup_channel(
            times, [(r[6] * 0.28, r[6] * 1.20) for r in full], "translate", channel
        )
    }

    # Attachment-aware petite, centered anime mouth proportions matching F01_idle_ref!
    mx0, my0 = IDLE_REST["mouth_trans"]
    mrot0 = IDLE_REST["mouth_rot"]
    msx0, msy0 = IDLE_REST["mouth_scale"]

    def _mouth_geom(r, art):
        _, _, _, _, _, _, brow, smile, jaw, _ = r
        if art == "action_laugh":
            sx = round(0.81 + 0.025 * max(0.0, smile), 4)
            sy = round(0.79 + 0.045 * jaw, 4)
            tx = round(mx0 + 0.12 - 0.15 * smile, 4)
            ty = round(my0 + 0.15 + 0.16 * jaw, 4)
            rot = round(mrot0 + 0.80 * smile, 4)
            sm = (round(-0.55 * smile, 4), round(0.90 * smile, 4))
            cn = (round(-0.22 * smile - 0.15 * jaw, 4), round(0.55 * smile, 4))
            jw = (round(0.08 * jaw, 4), round(-min(1.05, jaw * min(1.05, jaw_depth)), 4))
        elif art == "action_teeth":
            sx = 0.79
            sy = round(0.78 + 0.03 * jaw, 4)
            tx = round(mx0 + 0.18, 4)
            ty = round(my0 + 0.28, 4)
            rot = round(mrot0 - 0.45 * max(0.0, brow), 4)
            sm = (0.0, round(-0.22 * max(0.0, brow), 4))
            cn = (0.0, round(-0.14 * max(0.0, brow), 4))
            jw = (0.0, round(-min(0.55, jaw * 0.50), 4))
        else:  # action_smile
            sx = round(msx0 + 0.025 * smile, 4)
            sy = round(msy0 + 0.028 * max(0.0, smile) - 0.02 * max(0.0, -smile), 4)
            tx = round(mx0 - 0.24 * smile, 4)
            ty = round(my0 + 0.20 * smile, 4)
            rot = round(mrot0 + 0.95 * smile - 0.75 * max(0.0, brow), 4)
            sm = (round(-0.75 * smile, 4), round(1.15 * smile - 0.35 * brow, 4))
            cn = (round(-0.28 * smile, 4), round(0.72 * smile - 0.25 * brow, 4))
            jw = (0.0, round(-0.35 * jaw, 4))
        return (sx, sy), (tx, ty), rot, sm, cn, jw

    m_scale_pts = []
    m_trans_pts = []
    m_rot_pts = []
    sm_pts = []
    cn_pts = []
    jw_pts = []
    for r in full:
        art = _mouth_at(mouth_swaps, r[0])
        sc, tr, rot, sm, cn, jw = _mouth_geom(r, art)
        t = r[0]
        m_scale_pts.append((t, sc))
        m_trans_pts.append((t, tr))
        m_rot_pts.append((t, rot))
        sm_pts.append((t, sm))
        cn_pts.append((t, cn))
        jw_pts.append((t + (0.008 if 0.0 < t < length - 0.012 else 0.0), jw))

    def _sample_row(t):
        if t <= full[0][0]:
            return full[0]
        if t >= full[-1][0]:
            return full[-1]
        for a, b_row in pairwise(full):
            if a[0] <= t <= b_row[0]:
                u = (t - a[0]) / max(1e-6, b_row[0] - a[0])
                return tuple(a[i] + (b_row[i] - a[i]) * u for i in range(len(a)))
        return full[-1]

    # Full-closure zero-stutter lip bridge around EVERY mouth attachment transition!
    # Closes action_laugh / action_teeth all the way down to a sy=0.05 closed lip line over ~105ms
    # (6+ smooth frames at 60fps), swaps cleanly into compressed action_smile (sy=0.36) at the exact
    # same translate/rotate/zero-deform anchor, then gently eases open over 75ms (zero 1-frame snap!).
    swap_windows = [
        (max(0.003, t_cur - 0.105), min(length - 0.003, t_cur + 0.095))
        for (_, a_p), (t_cur, a_c) in pairwise(mouth_swaps)
        if a_p != a_c and 0.005 < t_cur < length - 0.005
    ]

    def _clear_near_swaps(pts):
        out = []
        for t, v in pts:
            if t <= 0.002 or t >= length - 0.002:
                out.append((t, v))
                continue
            if any(lo < t < hi for lo, hi in swap_windows):
                continue
            out.append((t, v))
        return out

    m_scale_pts = _clear_near_swaps(m_scale_pts)
    m_trans_pts = _clear_near_swaps(m_trans_pts)
    m_rot_pts = _clear_near_swaps(m_rot_pts)
    sm_pts = _clear_near_swaps(sm_pts)
    cn_pts = _clear_near_swaps(cn_pts)
    jw_pts = _clear_near_swaps(jw_pts)

    for (t_prev, art_prev), (t_cur, art_cur) in pairwise(mouth_swaps):
        if art_prev == art_cur or t_cur <= 0.005 or t_cur >= length - 0.005:
            continue
        tr_meet = (mx0, round(my0 + 0.12, 4))
        rot_meet = mrot0
        if art_prev == "action_smile" and art_cur in ("action_laugh", "action_teeth"):
            pre_t = max(0.004, t_cur - 0.048)
            mid_post = min(length - 0.008, t_cur + 0.044)
            post_t = min(length - 0.004, t_cur + 0.092)
            sc_pre, tr_pre, rot_pre, sm_pre, cn_pre, jw_pre = _mouth_geom(_sample_row(pre_t), art_prev)
            sc_post, tr_post, rot_post, sm_post, cn_post, jw_post = _mouth_geom(_sample_row(post_t), art_cur)
            m_scale_pts.extend([
                (pre_t, sc_pre),
                (t_cur - 0.004, (0.91, 0.28)),
                (t_cur, (sc_post[0] * 1.06, 0.05)),
                (mid_post, (sc_post[0] * 1.02, round(sc_post[1] * 0.50, 4))),
                (post_t, sc_post),
            ])
            m_trans_pts.extend([(pre_t, tr_pre), (t_cur - 0.004, tr_meet), (t_cur, tr_meet), (post_t, tr_post)])
            m_rot_pts.extend([(pre_t, rot_pre), (t_cur - 0.004, rot_meet), (t_cur, rot_meet), (post_t, rot_post)])
            sm_pts.extend([(pre_t, sm_pre), (t_cur - 0.004, (0.0, 0.0)), (t_cur, (0.0, 0.0)), (post_t, sm_post)])
            cn_pts.extend([(pre_t, cn_pre), (t_cur - 0.004, (0.0, 0.0)), (t_cur, (0.0, 0.0)), (post_t, cn_post)])
            jw_pts.extend([(pre_t, jw_pre), (t_cur, (0.0, 0.0)), (post_t, jw_post)])
        elif art_prev in ("action_laugh", "action_teeth") and art_cur == "action_smile":
            pre_t = max(0.004, t_cur - 0.105)
            mid_pre = max(0.008, t_cur - 0.048)
            post_t = min(length - 0.004, t_cur + 0.080)
            sc_pre, tr_pre, rot_pre, sm_pre, cn_pre, jw_pre = _mouth_geom(_sample_row(pre_t), art_prev)
            sc_post, tr_post, rot_post, sm_post, cn_post, jw_post = _mouth_geom(_sample_row(post_t), art_cur)
            m_scale_pts.extend([
                (pre_t, sc_pre),
                (mid_pre, (round((sc_pre[0] + 0.92) * 0.5, 4), round(sc_pre[1] * 0.42, 4))),
                (t_cur - 0.004, (0.91, 0.05)),
                (t_cur, (0.91, 0.28)),
                (post_t, sc_post),
            ])
            m_trans_pts.extend([(pre_t, tr_pre), (t_cur - 0.004, tr_meet), (t_cur, tr_meet), (post_t, tr_post)])
            m_rot_pts.extend([(pre_t, rot_pre), (t_cur - 0.004, rot_meet), (t_cur, rot_meet), (post_t, rot_post)])
            sm_pts.extend([(pre_t, sm_pre), (t_cur - 0.004, (0.0, 0.0)), (t_cur, (0.0, 0.0)), (post_t, sm_post)])
            cn_pts.extend([(pre_t, cn_pre), (t_cur - 0.004, (0.0, 0.0)), (t_cur, (0.0, 0.0)), (post_t, cn_post)])
            jw_pts.extend([(pre_t, jw_pre), (t_cur - 0.004, (0.0, 0.0)), (t_cur, (0.0, 0.0)), (post_t, jw_post)])
        else:
            pre_t = max(0.004, t_cur - 0.065)
            post_t = min(length - 0.004, t_cur + 0.075)
            sc_pre, tr_pre, rot_pre, sm_pre, cn_pre, jw_pre = _mouth_geom(_sample_row(pre_t), art_prev)
            sc_post, tr_post, rot_post, sm_post, cn_post, jw_post = _mouth_geom(_sample_row(post_t), art_cur)
            m_scale_pts.extend([(pre_t, sc_pre), (t_cur - 0.004, (0.86, 0.05)), (t_cur, (0.86, 0.05)), (post_t, sc_post)])
            m_trans_pts.extend([(pre_t, tr_pre), (t_cur, tr_meet), (post_t, tr_post)])
            m_rot_pts.extend([(pre_t, rot_pre), (t_cur, rot_meet), (post_t, rot_post)])
            sm_pts.extend([(pre_t, sm_pre), (t_cur, (0.0, 0.0)), (post_t, sm_post)])
            cn_pts.extend([(pre_t, cn_pre), (t_cur, (0.0, 0.0)), (post_t, cn_post)])
            jw_pts.extend([(pre_t, jw_pre), (t_cur, (0.0, 0.0)), (post_t, jw_post)])

    b["mouth_rig"] = {
        "scale": _dedup_channel([p[0] for p in m_scale_pts], [p[1] for p in m_scale_pts], "scale", channel),
        "translate": _dedup_channel([p[0] for p in m_trans_pts], [p[1] for p in m_trans_pts], "translate", channel),
        "rotate": _dedup_channel([p[0] for p in m_rot_pts], [p[1] for p in m_rot_pts], "rotate", channel),
    }
    b["action_smile"] = {
        "translate": _dedup_channel([p[0] for p in sm_pts], [p[1] for p in sm_pts], "translate", channel)
    }
    b["action_corner"] = {
        "translate": _dedup_channel([p[0] for p in cn_pts], [p[1] for p in cn_pts], "translate", channel)
    }
    b["action_jaw"] = {
        "translate": _dedup_channel([p[0] for p in jw_pts], [p[1] for p in jw_pts], "translate", channel)
    }


def _apply_idle_loop(rig, channel):
    """Refined continuous System 1 idle_loop using deformable action_* face meshes (0px swap)."""
    clip = rig["animations"]["idle_loop"]
    slots = clip["slots"]
    bones = clip["bones"]
    length = 2.8

    slots["head_face_base"] = {"attachment": [{"time": 0, "name": "head_face_base"}]}
    slots["face_micro_base"] = {
        "attachment": [{"time": 0, "name": "face_micro_base"}],
        "rgba": [{"time": 0, "color": "ffffff00"}],
    }
    slots["face_native_expr"] = {"attachment": [{"time": 0, "name": None}]}
    slots["hair_bangs_front"] = {"attachment": [{"time": 0, "name": "hair_bangs_front"}]}
    slots["hairpin_star_l"] = {"attachment": [{"time": 0, "name": "hairpin_star_l"}]}
    bones["hairpin_star_l"]["translate"] = channel([0, length], [(-1, -1), (-1, -1)], "translate")
    slots["neck"] = {"attachment": [{"time": 0, "name": None}]}

    t_close, t_open = 1.97, 2.055
    _set_eye_slots(slots, closed_windows_r=[(t_close, t_open)], closed_windows_l=[(t_close, t_open)], length=length)
    _swap(slots, "mouth_rig", (0.0, "action_smile"))

    bones["eye_r_iris"] = {
        "scale": channel([0, length], [(1.0, 1.0), (1.0, 1.0)], "scale"),
        "translate": channel(
            [0, 0.9, 1.4, 2.2, length],
            [(1.55, 0.2), (1.95, 0.35), (1.55, 0.2), (1.75, 0.35), (1.55, 0.2)],
            "translate",
        ),
    }
    bones["eye_l_iris"] = {
        "scale": channel([0, length], [(1.0, 1.0), (1.0, 1.0)], "scale"),
        "translate": channel(
            [0, 0.9, 1.4, 2.2, length],
            [(0.75, 0.2), (1.05, 0.32), (0.75, 0.2), (0.9, 0.32), (0.75, 0.2)],
            "translate",
        ),
    }
    lid_sc, lid_tr = _compose_lid_with_windows(
        [0.0, 1.4, length], [0.94, 0.96, 0.94], [(t_close, t_open)], length, channel
    )
    bones["eye_r_lid"] = {"scale": lid_sc, "translate": lid_tr}
    bones["eye_l_lid"] = {"scale": deepcopy(lid_sc), "translate": deepcopy(lid_tr)}

    bones["brow_r"] = {
        "translate": channel(
            [0, 1.4, 1.97, 2.15, length],
            [(-0.2, 1.0), (-0.4, 1.7), (-0.15, 0.3), (-0.2, 1.1), (-0.2, 1.0)],
            "translate",
        ),
        "rotate": channel([0, 1.4, 1.97, 2.15, length], [3.5, 4.8, 2.7, 3.5, 3.5], "rotate"),
    }
    bones["brow_l"] = {
        "translate": channel(
            [0, 1.4, 1.97, 2.15, length],
            [(0.2, 0.85), (0.4, 1.45), (0.15, 0.25), (0.2, 0.95), (0.2, 0.85)],
            "translate",
        ),
        "rotate": channel([0, 1.4, 1.97, 2.15, length], [-3.0, -4.2, -2.2, -3.0, -3.0], "rotate"),
    }
    bones["mouth_rig"] = {
        "translate": channel([0, 1.4, length], [(0.0, 0.45), (0.2, 0.85), (0.0, 0.45)], "translate"),
        "rotate": channel([0, 1.4, length], [2.4, 3.2, 2.4], "rotate"),
        "scale": channel([0, 1.4, length], [(0.96, 0.95), (0.99, 0.98), (0.96, 0.95)], "scale"),
    }
    for bn in ("action_brow_r", "action_brow_l", "action_lash_r", "action_lash_l", "action_jaw"):
        bones[bn] = {"translate": channel([0, length], [(0.0, 0.0), (0.0, 0.0)], "translate")}
    bones["action_smile"] = {
        "translate": channel([0, 1.4, length], [(0.0, 0.0), (-0.25, 0.42), (0.0, 0.0)], "translate")
    }
    bones["action_corner"] = {
        "translate": channel([0, 1.4, length], [(0.0, 0.0), (-0.10, 0.22), (0.0, 0.0)], "translate")
    }


def _apply_core_five(rig, channel, idle_draw_order):
    """Apply balanced, expressive, non-harsh 60-240 FPS System 1 faces to the 5 core attack tracks."""
    # 0: card_light_strike — joyful playful right-eye wink + petite bright laugh
    _apply_face_beats(
        rig["animations"]["card_light_strike"],
        0.66,
        [
            (0.055, 0.98, 0.98, 1.01, 0.8, 0.3, -0.22, 0.35, 0.0, 0.22),
            (0.115, 0.96, 0.98, 1.02, 1.5, 0.7, -0.32, 0.65, 0.25, 0.30),
            (0.165, 0.94, 0.96, 1.02, 1.6, 0.7, -0.36, 0.88, 0.80, 0.32),
            (0.240, 0.94, 0.96, 1.01, 1.4, 0.6, -0.34, 0.90, 0.85, 0.28),
            (0.330, 0.98, 0.98, 1.01, 0.9, 0.3, -0.24, 0.62, 0.35, 0.18),
            (0.450, 0.96, 0.96, 1.00, 0.4, 0.1, -0.10, 0.28, 0.0, 0.08),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.105, "action_laugh"), (0.390, "action_smile")],
        wink_r=[(0.123, 0.292)],
        jaw_depth=1.0,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # 1: card_heavy_predator — sharp focused lunge, lustrous eyes (>=0.94), brief petite clenched grit at peak
    _apply_face_beats(
        rig["animations"]["card_heavy_predator"],
        0.96,
        [
            (0.050, 0.84, 0.84, 0.96, 1.0, 0.2, 0.34, 0.08, 0.0, 0.0),
            (0.110, 0.80, 0.80, 0.94, 1.6, 0.5, 0.50, 0.0, 0.45, 0.0),
            (0.175, 0.92, 0.92, 0.94, 1.9, 0.7, 0.54, 0.0, 0.72, 0.0),
            (0.250, 0.88, 0.88, 0.95, 1.8, 0.6, 0.50, 0.0, 0.55, 0.0),
            (0.365, 0.82, 0.82, 0.95, 1.4, 0.4, 0.40, 0.14, 0.15, 0.10),
            (0.540, 0.88, 0.88, 0.98, 0.8, 0.2, 0.16, 0.30, 0.0, 0.15),
            (0.730, 0.94, 0.94, 1.00, 0.2, 0.0, 0.0, 0.16, 0.0, 0.05),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.095, "action_teeth"), (0.375, "action_smile")],
        jaw_depth=0.55,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # 2: card_combo_skewer — sleek composed sharp assassin focus
    _apply_face_beats(
        rig["animations"]["card_combo_skewer"],
        0.51,
        [
            (0.052, 0.84, 0.84, 0.96, 1.0, 0.2, 0.32, 0.20, 0.0, 0.08),
            (0.115, 0.92, 0.92, 0.95, 1.7, 0.6, 0.44, 0.26, 0.08, 0.10),
            (0.175, 0.90, 0.90, 0.96, 1.7, 0.5, 0.42, 0.38, 0.10, 0.14),
            (0.260, 0.84, 0.84, 0.96, 1.2, 0.3, 0.30, 0.46, 0.04, 0.18),
            (0.380, 0.88, 0.88, 0.98, 0.7, 0.2, 0.14, 0.28, 0.0, 0.10),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # 3: card_combo_return — cool confident mid-combo backhand smirk (NO harsh teeth scowl!)
    _apply_face_beats(
        rig["animations"]["card_combo_return"],
        0.52,
        [
            (0.000, 0.86, 0.86, 0.96, 1.2, 0.3, 0.28, 0.26, 0.0, 0.12),
            (0.070, 0.84, 0.84, 0.96, 1.4, 0.2, 0.34, 0.42, 0.0, 0.22),
            (0.155, 0.82, 0.84, 0.95, 1.7, 0.4, 0.36, 0.62, 0.05, 0.32),
            (0.240, 0.86, 0.88, 0.96, 1.5, 0.5, 0.26, 0.58, 0.0, 0.26),
            (0.370, 0.90, 0.90, 0.98, 0.8, 0.2, 0.12, 0.28, 0.0, 0.12),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        start_rest=False,
        end_rest=True,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # 4: card_combo_drive — exhilarating confident finisher (bright eyes, soft brows, petite laugh!)
    _apply_face_beats(
        rig["animations"]["card_combo_drive"],
        0.61,
        [
            (0.000, 0.86, 0.86, 0.96, 1.2, 0.3, 0.24, 0.30, 0.0, 0.14),
            (0.075, 0.92, 0.92, 0.97, 1.5, 0.5, 0.14, 0.45, 0.18, 0.16),
            (0.155, 0.98, 0.98, 0.97, 1.7, 0.7, 0.08, 0.78, 0.82, 0.20),
            (0.230, 0.96, 0.96, 0.98, 1.6, 0.6, 0.06, 0.84, 0.85, 0.22),
            (0.340, 0.90, 0.90, 0.98, 1.1, 0.3, -0.08, 0.66, 0.35, 0.20),
            (0.470, 0.95, 0.95, 1.00, 0.4, 0.1, -0.10, 0.35, 0.0, 0.10),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.095, "action_laugh"), (0.390, "action_smile")],
        jaw_depth=1.0,
        start_rest=False,
        end_rest=True,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )


def _apply_shiv_family(rig, channel, idle_draw_order):
    """Distinct, expressive 60-240 FPS System 1 acting for all 5 thrown-blade clips."""
    length = 0.66
    _apply_face_beats(
        rig["animations"]["card_shiv"],
        length,
        [
            (0.055, 0.98, 0.98, 1.01, 0.8, 0.3, -0.22, 0.35, 0.0, 0.22),
            (0.120, 0.96, 0.98, 1.02, 1.4, 0.6, -0.32, 0.68, 0.25, 0.30),
            (0.180, 0.94, 0.94, 1.01, 1.6, 0.7, -0.36, 0.86, 0.80, 0.32),
            (0.245, 0.94, 0.96, 1.01, 1.3, 0.5, -0.30, 0.82, 0.82, 0.28),
            (0.355, 0.98, 0.98, 1.01, 0.7, 0.2, -0.18, 0.52, 0.22, 0.16),
            (0.510, 0.95, 0.95, 1.00, 0.2, 0.0, -0.06, 0.16, 0.0, 0.06),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.105, "action_laugh"), (0.375, "action_smile")],
        wink_r=[(0.135, 0.285)],
        jaw_depth=0.95,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_dagger_throw"],
        length,
        [
            (0.065, 0.88, 0.88, 0.97, 1.0, 0.3, 0.18, 0.28, 0.0, 0.24),
            (0.145, 0.82, 0.84, 0.95, 1.7, 0.6, 0.28, 0.60, 0.0, 0.38),
            (0.215, 0.84, 0.86, 0.96, 1.8, 0.5, 0.22, 0.72, 0.0, 0.34),
            (0.320, 0.86, 0.88, 0.97, 1.3, 0.2, 0.10, 0.52, 0.0, 0.24),
            (0.490, 0.92, 0.92, 0.99, 0.4, 0.1, 0.02, 0.18, 0.0, 0.08),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_flechettes"],
        length,
        [
            (0.070, 0.88, 0.88, 0.98, 0.8, 0.0, 0.12, 0.32, 0.0, 0.12),
            (0.155, 0.99, 0.99, 1.02, 1.6, 0.6, -0.30, 0.76, 0.62, 0.24),
            (0.235, 1.01, 1.01, 1.02, 1.7, 0.7, -0.34, 0.88, 0.82, 0.26),
            (0.340, 0.98, 0.98, 1.01, 1.0, 0.4, -0.20, 0.60, 0.32, 0.16),
            (0.500, 0.95, 0.95, 1.00, 0.3, 0.1, -0.05, 0.18, 0.0, 0.05),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.115, "action_laugh"), (0.385, "action_smile")],
        jaw_depth=0.95,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_pinpoint"],
        length,
        [
            (0.055, 0.84, 0.84, 0.96, 1.2, 0.2, 0.34, 0.12, 0.0, 0.0),
            (0.130, 0.76, 0.76, 0.94, 1.8, 0.4, 0.48, 0.18, 0.0, 0.0),
            (0.240, 0.75, 0.75, 0.94, 1.9, 0.5, 0.50, 0.24, 0.0, 0.0),
            (0.365, 0.82, 0.82, 0.96, 1.5, 0.3, 0.36, 0.32, 0.0, 0.08),
            (0.515, 0.90, 0.90, 0.98, 0.5, 0.1, 0.12, 0.14, 0.0, 0.0),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # card_ricochet: sparkling bright two-eye mischievous grin (NO lopsided far-eye-only wink!)
    _apply_face_beats(
        rig["animations"]["card_ricochet"],
        length,
        [
            (0.065, 0.96, 0.96, 1.01, 0.7, 0.3, -0.20, 0.36, 0.0, 0.20),
            (0.150, 0.98, 0.98, 1.02, 1.4, 0.6, -0.32, 0.72, 0.36, 0.28),
            (0.245, 0.96, 0.96, 1.01, 1.6, 0.6, -0.30, 0.84, 0.72, 0.30),
            (0.360, 0.96, 0.96, 1.01, 1.0, 0.3, -0.18, 0.56, 0.18, 0.20),
            (0.510, 0.95, 0.95, 1.00, 0.3, 0.0, -0.05, 0.18, 0.0, 0.06),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.145, "action_laugh"), (0.370, "action_smile")],
        jaw_depth=0.90,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )


def _apply_guard_family(rig, channel, idle_draw_order):
    """Bespoke 60-240 FPS System 1 expressions for the 5 defensive/guard clips."""
    _apply_face_beats(
        rig["animations"]["card_defend"],
        0.88,
        [
            (0.080, 0.86, 0.86, 0.96, 1.1, 0.2, 0.32, 0.12, 0.0, 0.0),
            (0.180, 0.80, 0.80, 0.94, 1.7, 0.4, 0.48, 0.20, 0.0, 0.0),
            (0.340, 0.82, 0.82, 0.95, 1.8, 0.4, 0.44, 0.26, 0.0, 0.08),
            (0.520, 0.88, 0.88, 0.97, 1.0, 0.2, 0.24, 0.24, 0.0, 0.10),
            (0.710, 0.92, 0.92, 0.99, 0.3, 0.0, 0.08, 0.08, 0.0, 0.0),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_deflect"],
        1.20,
        [
            (0.100, 0.84, 0.84, 0.96, 1.2, 0.2, 0.36, 0.10, 0.0, 0.0),
            (0.280, 0.82, 0.82, 0.95, 1.7, 0.5, 0.42, 0.26, 0.0, 0.16),
            (0.450, 0.86, 0.88, 0.98, 1.5, 0.5, -0.20, 0.72, 0.0, 0.36),
            (0.660, 0.88, 0.90, 0.99, 1.1, 0.4, -0.24, 0.64, 0.0, 0.30),
            (0.920, 0.92, 0.92, 1.00, 0.4, 0.1, -0.06, 0.22, 0.0, 0.12),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_hand_trick"],
        0.88,
        [
            (0.100, 0.92, 0.92, 1.00, 0.8, 0.3, -0.20, 0.36, 0.0, 0.24),
            (0.240, 0.92, 0.90, 1.01, 1.5, 0.6, -0.32, 0.76, 0.0, 0.36),
            (0.430, 0.94, 0.92, 1.01, 1.2, 0.5, -0.28, 0.72, 0.0, 0.32),
            (0.640, 0.94, 0.94, 1.00, 0.5, 0.2, -0.12, 0.28, 0.0, 0.14),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        wink_r=[(0.210, 0.395)],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_mirage"],
        0.88,
        [
            (0.110, 0.82, 0.82, 0.97, 0.7, -0.2, -0.12, 0.26, 0.0, 0.16),
            (0.280, 0.74, 0.74, 0.96, 1.1, -0.3, -0.22, 0.50, 0.0, 0.22),
            (0.480, 0.76, 0.76, 0.97, 0.9, -0.2, -0.16, 0.44, 0.0, 0.18),
            (0.680, 0.88, 0.88, 0.99, 0.4, 0.0, -0.06, 0.18, 0.0, 0.08),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_untouchable"],
        0.88,
        [
            (0.100, 0.86, 0.88, 0.97, 1.2, -0.1, 0.10, 0.34, 0.0, 0.26),
            (0.250, 0.78, 0.80, 0.96, 1.8, -0.2, 0.14, 0.64, 0.0, 0.36),
            (0.460, 0.82, 0.84, 0.97, 1.5, -0.1, 0.06, 0.56, 0.0, 0.28),
            (0.670, 0.90, 0.90, 0.99, 0.5, 0.0, 0.02, 0.20, 0.0, 0.10),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )


def _apply_backflip_star(rig, channel, idle_draw_order):
    """Joyful star-catching acrobatics with bright petite laugh and celebratory landing blink."""
    _apply_face_beats(
        rig["animations"]["card_backflip_star"],
        0.96,
        [
            (0.085, 0.86, 0.86, 0.97, 0.7, 0.3, 0.16, 0.28, 0.0, 0.12),
            (0.195, 0.98, 0.98, 1.01, 1.2, 0.7, -0.30, 0.74, 0.50, 0.22),
            (0.360, 1.01, 1.01, 1.02, 1.5, 0.8, -0.36, 0.90, 0.85, 0.26),
            (0.510, 1.00, 1.00, 1.02, 1.3, 0.7, -0.34, 0.84, 0.72, 0.22),
            (0.625, 0.94, 0.94, 1.00, 0.8, 0.3, -0.18, 0.52, 0.12, 0.16),
            (0.790, 0.96, 0.96, 1.01, 0.4, 0.2, -0.20, 0.40, 0.0, 0.14),
            (0.890, 0.95, 0.95, 1.00, 0.1, 0.0, -0.05, 0.14, 0.0, 0.04),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.215, "action_laugh"), (0.585, "action_smile")],
        wink_r=[(0.655, 0.725)],
        wink_l=[(0.655, 0.725)],
        jaw_depth=0.95,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )


def _apply_venom_trio(rig, channel, idle_draw_order):
    """Synced facial acting for Deadly Poison, Crippling Cloud (Haze), and Poisoned Stab."""
    _apply_face_beats(
        rig["animations"]["card_brew_deadly_poison"],
        1.32,
        [
            (0.110, 0.90, 0.90, 0.99, 0.8, -0.3, -0.14, 0.32, 0.0, 0.22),
            (0.220, 0.98, 0.98, 1.01, 1.3, 0.5, -0.30, 0.66, 0.32, 0.30),
            (0.340, 0.96, 0.99, 1.02, 1.7, 0.7, -0.36, 0.86, 0.80, 0.34),
            (0.510, 0.96, 0.98, 1.02, 1.5, 0.5, -0.32, 0.80, 0.72, 0.30),
            (0.740, 0.90, 0.90, 1.00, 1.0, 0.2, -0.20, 0.54, 0.08, 0.24),
            (1.030, 0.92, 0.92, 0.99, 0.5, -0.1, -0.08, 0.26, 0.0, 0.14),
            (1.200, 0.94, 0.94, 1.00, 0.1, 0.0, 0.0, 0.08, 0.0, 0.04),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile"), (0.245, "action_laugh"), (0.665, "action_smile")],
        wink_r=[(0.305, 0.495)],
        jaw_depth=0.95,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    _apply_face_beats(
        rig["animations"]["card_brew_haze"],
        1.32,
        [
            (0.140, 0.80, 0.82, 0.97, 0.8, -0.2, -0.08, 0.30, 0.0, 0.22),
            (0.360, 0.74, 0.76, 0.95, 1.2, -0.1, 0.10, 0.50, 0.0, 0.30),
            (0.620, 0.96, 0.96, 1.00, 1.8, 0.5, -0.26, 0.74, 0.10, 0.34),
            (0.810, 0.92, 0.94, 0.99, 1.5, 0.4, -0.22, 0.64, 0.05, 0.28),
            (1.060, 0.90, 0.90, 0.99, 0.6, 0.0, -0.06, 0.26, 0.0, 0.14),
            (1.210, 0.93, 0.93, 1.00, 0.2, 0.0, 0.0, 0.08, 0.0, 0.04),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )
    # card_brew_poisoned_stab: sleek sharp venom-assassin focus (NO harsh teeth scowl!)
    _apply_face_beats(
        rig["animations"]["card_brew_poisoned_stab"],
        1.04,
        [
            (0.060, 0.84, 0.84, 0.96, 1.1, 0.2, 0.36, 0.12, 0.0, 0.08),
            (0.155, 0.86, 0.86, 0.95, 1.8, 0.6, 0.48, 0.24, 0.0, 0.14),
            (0.265, 0.84, 0.84, 0.95, 1.7, 0.5, 0.44, 0.34, 0.0, 0.18),
            (0.455, 0.84, 0.84, 0.97, 1.3, 0.3, 0.26, 0.44, 0.0, 0.24),
            (0.680, 0.90, 0.92, 0.99, 0.6, 0.2, -0.14, 0.48, 0.0, 0.26),
            (0.890, 0.94, 0.94, 1.00, 0.2, 0.0, -0.04, 0.14, 0.0, 0.06),
        ],
        channel,
        mouth_swaps=[(0.0, "action_smile")],
        jaw_depth=0.45,
        idle_draw_order=idle_draw_order,
        unify_crown=False,
    )


# Balanced, non-harsh anime archetype pose profiles for the 51 native_expr clips:
# (lid_r, lid_l, iris_s, gaze_x, gaze_y, brow_tension, smile_curl, jaw_open, asym_brow)
_ARCHETYPE = {
    "expr_01_default_predator": (0.84, 0.84, 0.96, 1.50, 0.35, 0.34, 0.40, 0.00, 0.18),
    "expr_02_blink":            (0.80, 0.80, 0.99, 0.40, -0.15, -0.16, 0.32, 0.00, 0.10),
    # Cool sharp composed anime assassin gaze (NO crazy bug-eyes, NO angry-brow laugh!)
    "expr_03_attack_sharp":     (0.86, 0.86, 0.95, 1.80, 0.55, 0.46, 0.36, 0.00, 0.16),
    # Joyful theatrical climax (for card_grand_finale)
    "expr_03_climax_joy":       (0.98, 0.98, 1.01, 1.55, 0.65, -0.30, 0.86, 0.80, 0.26),
    "expr_04_cast_smug":        (0.84, 0.86, 0.98, 1.35, 0.30, -0.22, 0.72, 0.00, 0.36),
    "expr_04_strategist":       (0.78, 0.80, 0.96, 1.50, 0.10, 0.14, 0.46, 0.00, 0.24),
    "expr_04_alchemist":        (0.82, 0.84, 0.96, 1.60, 0.35, -0.10, 0.78, 0.05, 0.38),
    "expr_04_exhilarated":      (0.99, 0.99, 1.01, 1.45, 0.60, -0.32, 0.84, 0.72, 0.24),
    "expr_04_cool_assassin":    (0.78, 0.78, 0.94, 1.70, 0.35, 0.48, 0.18, 0.00, 0.14),
    # Sympathetic hit wince: clean brow gap above closed lashes + petite centered teeth
    "expr_05_hurt_wince":       (0.76, 0.76, 0.95, -0.50, 0.20, 0.52, -0.28, 0.55, 0.00),
    # Dignified defiant focus: cool, resilient, pretty (NO snarling goblin grimace!)
    "expr_06_low_hp_defiant":   (0.78, 0.78, 0.94, 1.65, 0.40, 0.48, -0.14, 0.00, 0.00),
}


def _apply_native_expr_clip(rig, name, length, cues, channel, idle_draw_order):
    """Synthesize smooth 60-240 FPS System 1 acting from a clip's emotional cue schedule."""
    clip = rig["animations"][name]

    # Special case 1: low_health_loop (1.50s seamless dignified resilient breathing loop + quick blink)
    if name == "low_health_loop":
        _apply_face_beats(
            clip,
            length,
            [
                (0.000, 0.78, 0.78, 0.94, 1.55, 0.35, 0.46, -0.14, 0.0, 0.0),
                (0.450, 0.82, 0.82, 0.95, 1.75, 0.45, 0.40, -0.10, 0.0, 0.0),
                (0.880, 0.78, 0.78, 0.94, 1.60, 0.35, 0.48, -0.16, 0.0, 0.0),
                (1.220, 0.81, 0.81, 0.95, 1.68, 0.42, 0.42, -0.12, 0.0, 0.0),
                (1.500, 0.78, 0.78, 0.94, 1.55, 0.35, 0.46, -0.14, 0.0, 0.0),
            ],
            channel,
            mouth_swaps=[(0.0, "action_smile")],
            wink_r=[(1.040, 1.115)],
            wink_l=[(1.040, 1.115)],
            jaw_depth=0.45,
            start_rest=False,
            end_rest=False,
            idle_draw_order=idle_draw_order,
            unify_crown=True,
        )
        return

    # Special case 2: die (1.25s terminal: brief sympathetic hit wince -> dignified defiant hold)
    if name == "die":
        _apply_face_beats(
            clip,
            length,
            [
                (0.000, 0.94, 0.94, 1.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.0),
                (0.072, 0.76, 0.76, 0.95, -0.50, 0.20, 0.52, -0.28, 0.55, 0.0),
                (0.360, 0.76, 0.76, 0.94, -0.35, 0.15, 0.50, -0.24, 0.45, 0.0),
                (0.520, 0.80, 0.80, 0.94, 1.35, 0.30, 0.48, -0.16, 0.00, 0.0),
                (0.880, 0.76, 0.76, 0.94, 1.50, 0.35, 0.46, -0.16, 0.00, 0.0),
                (1.250, 0.75, 0.75, 0.94, 1.40, 0.28, 0.44, -0.16, 0.00, 0.0),
            ],
            channel,
            mouth_swaps=[(0.0, "action_smile"), (0.056, "action_teeth"), (0.430, "action_smile")],
            wink_r=[(0.066, 0.415)],
            wink_l=[(0.066, 0.415)],
            jaw_depth=0.55,
            start_rest=False,
            end_rest=False,
            idle_draw_order=idle_draw_order,
            unify_crown=True,
        )
        return

    # Special case 3: card_survivor (0.94s) — calm resilient defensive block card (NOT pain wince!)
    if name == "card_survivor":
        _apply_face_beats(
            clip,
            length,
            [
                (0.085, 0.86, 0.86, 0.97, 1.00, 0.20, 0.30, 0.16, 0.0, 0.08),
                (0.240, 0.80, 0.80, 0.95, 1.60, 0.35, 0.44, 0.30, 0.0, 0.16),
                (0.490, 0.84, 0.86, 0.97, 1.35, 0.30, 0.16, 0.54, 0.0, 0.28),
                (0.730, 0.90, 0.90, 0.99, 0.45, 0.10, 0.04, 0.22, 0.0, 0.10),
            ],
            channel,
            mouth_swaps=[(0.0, "action_smile")],
            jaw_depth=0.45,
            start_rest=True,
            end_rest=True,
            idle_draw_order=idle_draw_order,
            unify_crown=True,
        )
        return

    # Special case 4: card_bullet_time (1.65s) — crisp calm close -> clear dilated focus -> cool smirk
    if name == "card_bullet_time":
        _apply_face_beats(
            clip,
            length,
            [
                (0.080, 0.80, 0.80, 0.98, 0.35, -0.10, -0.14, 0.24, 0.0, 0.08),
                (0.320, 0.80, 0.80, 0.97, 0.55, 0.00, 0.08, 0.28, 0.0, 0.08),
                (0.490, 0.99, 0.99, 0.94, 1.75, 0.50, 0.44, 0.38, 0.0, 0.16),
                (0.920, 0.84, 0.86, 0.96, 1.55, 0.35, -0.16, 0.74, 0.0, 0.34),
                (1.320, 0.88, 0.90, 0.98, 0.85, 0.15, -0.14, 0.48, 0.0, 0.24),
            ],
            channel,
            mouth_swaps=[(0.0, "action_smile")],
            wink_r=[(0.085, 0.345)],
            wink_l=[(0.085, 0.345)],
            jaw_depth=0.45,
            start_rest=True,
            end_rest=True,
            idle_draw_order=idle_draw_order,
            unify_crown=True,
        )
        return

    # Special case 5: card_wraith_form (1.60s) — ethereal serene close -> calm half-lidded mystery
    if name == "card_wraith_form":
        _apply_face_beats(
            clip,
            length,
            [
                (0.090, 0.78, 0.78, 0.98, 0.30, -0.15, -0.18, 0.28, 0.0, 0.10),
                (0.360, 0.78, 0.78, 0.96, 0.55, -0.08, -0.10, 0.34, 0.0, 0.14),
                (0.560, 0.74, 0.76, 0.94, 1.50, 0.20, 0.14, 0.58, 0.0, 0.26),
                (1.080, 0.75, 0.77, 0.95, 1.40, 0.15, 0.08, 0.54, 0.0, 0.24),
                (1.380, 0.88, 0.88, 0.98, 0.50, 0.05, 0.02, 0.22, 0.0, 0.08),
            ],
            channel,
            mouth_swaps=[(0.0, "action_smile")],
            wink_r=[(0.090, 0.390)],
            wink_l=[(0.090, 0.390)],
            jaw_depth=0.45,
            start_rest=True,
            end_rest=True,
            idle_draw_order=idle_draw_order,
            unify_crown=True,
        )
        return

    # Build normalized active cue intervals [(t_start, t_end, expr_name), ...]
    intervals = []
    for i, (t0, expr) in enumerate(cues):
        if expr is None:
            continue
        t1 = cues[i + 1][0] if i + 1 < len(cues) else max(t0 + 0.25, length - 0.11)
        t1 = min(t1, length - 0.06)
        if t1 > t0 + 0.04:
            intervals.append((t0, t1, expr))

    rows = []
    wink_r = []
    wink_l = []
    mouth_events = [(0.0, "action_smile")]
    cur_mouth = "action_smile"

    def set_mouth(t, target):
        nonlocal cur_mouth
        t = max(0.018, min(length - 0.025, t))
        if target != cur_mouth:
            if mouth_events and t - mouth_events[-1][0] < 0.025:
                mouth_events[-1] = (t, target)
            else:
                mouth_events.append((t, target))
            cur_mouth = target

    for idx_iv, (t0, t1, expr) in enumerate(intervals):
        span = t1 - t0
        ramp_in = min(0.075, span * 0.26) if t0 < 0.02 else min(0.055, span * 0.22)
        t_peak_a = t0 + ramp_in
        t_peak_b = max(t_peak_a + 0.03, t1 - min(0.075, span * 0.22))

        if expr == "expr_05_hurt_wince":
            prof = _ARCHETYPE[expr]
            close_start = max(0.062, t0 + 0.060)
            close_end = min(close_start + 0.34, max(close_start + 0.08, t1 - min(0.055, span * 0.16)))
            wink_r.append((close_start, close_end))
            wink_l.append((close_start, close_end))
            set_mouth(max(0.052, close_start - 0.008), "action_teeth")
            rows.append((t_peak_a, *prof))
            if t_peak_b > t_peak_a + 0.04:
                rows.append((t_peak_b, *prof))
        elif expr == "expr_02_blink":
            prof = _ARCHETYPE[expr]
            close_start = max(0.065, t0 + 0.065)
            close_end = min(close_start + 0.27, max(close_start + 0.14, t1 - 0.055))
            wink_r.append((close_start, close_end))
            wink_l.append((close_start, close_end))
            set_mouth(t_peak_a, "action_smile")
            rows.append((t_peak_a, *prof))
            if t_peak_b > t_peak_a + 0.05:
                rows.append((t_peak_b, *prof))
        elif expr == "expr_03_attack_fierce":
            if name in JOYFUL_CLIMAX_CLIPS:
                prof = _ARCHETYPE["expr_03_climax_joy"]
                set_mouth(max(0.045, t0 + 0.045), "action_laugh")
            else:
                # Cool, sharp, composed anime assassin attack focus (ZERO crazy bug-eyed laugh or ugly scowl!)
                prof = _ARCHETYPE["expr_03_attack_sharp"]
                set_mouth(max(0.045, t0 + 0.045), "action_smile")
            t_mid = (t_peak_a + t_peak_b) * 0.5
            rows.append((t_peak_a, *prof))
            if span > 0.35:
                rows.append((
                    t_mid,
                    min(1.00, prof[0] + 0.02),
                    min(1.00, prof[1] + 0.02),
                    prof[2],
                    prof[3] + 0.10,
                    prof[4] + 0.06,
                    prof[5] + (0.04 if prof[5] >= 0 else -0.04),
                    prof[6],
                    prof[7],
                    prof[8],
                ))
            if t_peak_b > t_peak_a + 0.05:
                rows.append((t_peak_b, *prof))
        elif expr == "expr_06_low_hp_defiant":
            if name in PAIN_RECOIL_CLIPS:
                prof = _ARCHETYPE["expr_06_low_hp_defiant"]
                set_mouth(max(0.045, t0 + 0.040), "action_smile")
            else:
                # card_murder, card_assassinate, card_the_hunt, card_malaise, card_nightmare -> cool assassin poise
                prof = _ARCHETYPE["expr_04_cool_assassin"]
                set_mouth(max(0.045, t0 + 0.040), "action_smile")
            rows.append((t_peak_a, *prof))
            if t_peak_b > t_peak_a + 0.05:
                rows.append((t_peak_b, *prof))
        elif expr == "expr_04_cast_smug":
            if name in STRATEGIST_CLIPS:
                prof = _ARCHETYPE["expr_04_strategist"]
                set_mouth(max(0.045, t0 + 0.045), "action_smile")
            elif name in ALCHEMIST_CLIPS:
                prof = _ARCHETYPE["expr_04_alchemist"]
                if name == "card_corrosive_wave" and span > 0.5:
                    set_mouth(t0 + span * 0.24, "action_laugh")
                    set_mouth(t0 + span * 0.68, "action_smile")
                else:
                    set_mouth(max(0.045, t0 + 0.045), "action_smile")
            elif name in EXHILARATED_CLIPS:
                prof = _ARCHETYPE["expr_04_exhilarated"]
                set_mouth(t0 + span * 0.16, "action_laugh")
                set_mouth(t0 + span * 0.72, "action_smile")
            else:
                prof = _ARCHETYPE["expr_04_cast_smug"]
                set_mouth(max(0.045, t0 + 0.045), "action_smile")
            rows.append((t_peak_a, *prof))
            if t_peak_b > t_peak_a + 0.05:
                rows.append((t_peak_b, *prof))
            if name in SMUG_WINK_CLIPS and span >= 0.42:
                if name != "card_grand_finale" or idx_iv == len(intervals) - 1:
                    w0 = t0 + span * 0.34
                    w1 = min(t1 - 0.10, w0 + 0.19)
                    if w1 > w0 + 0.09:
                        wink_r.append((w0, w1))
        else:  # expr_01_default_predator (card_blade_dance, card_after_image)
            prof = _ARCHETYPE["expr_01_default_predator"]
            rows.append((t_peak_a, *prof))
            if name == "card_blade_dance":
                set_mouth(0.24, "action_laugh")
                rows.append((0.46, 0.96, 0.96, 0.99, 1.65, 0.55, -0.22, 0.80, 0.70, 0.24))
                set_mouth(0.76, "action_smile")
                rows.append((0.86, *prof))
            else:
                # card_after_image: sleek ethereal half-lid confidence
                set_mouth(t_peak_a, "action_smile")
                rows.append((0.48, 0.76, 0.78, 0.96, 1.55, 0.20, 0.10, 0.58, 0.0, 0.28))
                rows.append((0.80, 0.86, 0.86, 0.98, 0.95, 0.12, 0.04, 0.32, 0.0, 0.14))

    if cur_mouth != "action_smile":
        last_t1 = intervals[-1][1] if intervals else length - 0.12
        set_mouth(min(length - 0.075, last_t1 - 0.02), "action_smile")

    clean_rows = []
    for r in sorted(rows, key=lambda x: x[0]):
        t = max(0.020, min(length - 0.030, r[0]))
        if clean_rows and t - clean_rows[-1][0] < 0.025:
            clean_rows[-1] = (clean_rows[-1][0], *r[1:])
        else:
            clean_rows.append((t, *r[1:]))

    jaw_depth = 0.55 if any(m[1] == "action_teeth" for m in mouth_events) else 0.95
    _apply_face_beats(
        clip,
        length,
        clean_rows,
        channel,
        mouth_swaps=mouth_events,
        wink_r=wink_r,
        wink_l=wink_l,
        jaw_depth=jaw_depth,
        start_rest=True,
        end_rest=True,
        idle_draw_order=idle_draw_order,
        unify_crown=True,
    )


def _polish_sys1_native_clip(rig, name, channel, idle_draw_order):
    """Preserve authored System 1 acting on the 16 native micro clips with uniform anime proportions."""
    clip = rig["animations"][name]
    length = _anim_length(clip)
    slots = clip["slots"]
    bones = clip["bones"]

    _set_common_head_and_crown(clip, length, idle_draw_order, channel, unify_crown=True)

    # Trim overly long closed-eye holds & eliminate lopsided far-eye-only winks
    if name in SYS1_CLOSED_WINDOW_OVERRIDES:
        ov = SYS1_CLOSED_WINDOW_OVERRIDES[name]
        _set_eye_slots(slots, closed_windows_r=ov["r"], closed_windows_l=ov["l"], length=length)

    # Upgrade raw region face slots to pixel-identical deformable action_* meshes
    slot_map = {
        "brow_r": {"brow_r": "action_brow_r"},
        "brow_l": {"brow_l": "action_brow_l"},
        "eye_r_lash_open": {"eye_r_lash_open": "action_eye_r_lash_open"},
        "eye_l_lash_open": {"eye_l_lash_open": "action_eye_l_lash_open"},
        "mouth_rig": {
            "mouth_01_smirk_fang": "action_smile",
            "mouth_02_grin_fierce": "action_laugh",
        },
    }
    for slot, mapping in slot_map.items():
        if slot in slots and "attachment" in slots[slot]:
            for fr in slots[slot]["attachment"]:
                art = fr.get("name")
                if art in mapping:
                    fr["name"] = mapping[art]

    for bn in (
        "action_brow_r",
        "action_brow_l",
        "action_lash_r",
        "action_lash_l",
        "action_smile",
        "action_corner",
        "action_jaw",
    ):
        bones[bn] = {"translate": channel([0, length], [(0.0, 0.0), (0.0, 0.0)], "translate")}

    # Clamp ALL interior iris/lid/brow keyframes to strict anime aesthetic bounds (100% idempotent!)
    for side in ("r", "l"):
        bn = f"eye_{side}_iris"
        tr = bones.get(bn, {}).get("translate")
        if tr and len(tr) >= 2:
            xlo, xhi, ylo, yhi = IRIS_BOUNDS[bn]
            ts = [fr["time"] for fr in tr]
            vals = [(_clamp(fr["x"], xlo, xhi), _clamp(fr["y"], ylo, yhi)) for fr in tr]
            bones[bn]["translate"] = _dedup_channel(ts, vals, "translate", channel)
        isc = bones.get(bn, {}).get("scale")
        if isc and len(isc) >= 2:
            ts = [fr["time"] for fr in isc]
            vals = [(_clamp(fr["x"], *IRIS_SCALE_BOUNDS), _clamp(fr["y"], *IRIS_SCALE_BOUNDS)) for fr in isc]
            bones[bn]["scale"] = _dedup_channel(ts, vals, "scale", channel)

        lbn = f"eye_{side}_lid"
        lsc = bones.get(lbn, {}).get("scale")
        if lsc and len(lsc) >= 2:
            ts = [fr["time"] for fr in lsc]
            vals = [(_clamp(fr["x"], 0.85, 1.04), _clamp(fr["y"], 0.05, OPEN_LID_BOUNDS[1])) for fr in lsc]
            bones[lbn]["scale"] = _dedup_channel(ts, vals, "scale", channel)

        bbn = f"brow_{side}"
        btr = bones.get(bbn, {}).get("translate")
        if btr and len(btr) >= 2:
            ts = [fr["time"] for fr in btr]
            vals = [(_clamp(fr["x"], *BROW_X_BOUNDS), _clamp(fr["y"], *BROW_Y_BOUNDS)) for fr in btr]
            bones[bbn]["translate"] = _dedup_channel(ts, vals, "translate", channel)
        brot = bones.get(bbn, {}).get("rotate")
        if brot and len(brot) >= 2:
            ts = [fr["time"] for fr in brot]
            vals = [_clamp(fr["value"], *BROW_ROT_BOUNDS) for fr in brot]
            bones[bbn]["rotate"] = _dedup_channel(ts, vals, "rotate", channel)

    if name != "relaxed_loop":
        def _pin_endpoints(bone, typ, rest_val):
            tr = bones.get(bone, {}).get(typ)
            if not tr or len(tr) < 2:
                return
            ts = [fr["time"] for fr in tr]
            vals = [fr["value"] if typ == "rotate" else (fr["x"], fr["y"]) for fr in tr]
            if ts[0] <= 0.001:
                vals[0] = rest_val
            else:
                ts.insert(0, 0.0)
                vals.insert(0, rest_val)
            if abs(ts[-1] - length) <= 0.002:
                vals[-1] = rest_val
            else:
                ts.append(length)
                vals.append(rest_val)
            bones[bone][typ] = _dedup_channel(ts, vals, typ, channel)

        _pin_endpoints("eye_r_lid", "scale", IDLE_REST["eye_r_lid_scale"])
        _pin_endpoints("eye_l_lid", "scale", IDLE_REST["eye_l_lid_scale"])
        _pin_endpoints("eye_r_iris", "translate", IDLE_REST["eye_r_iris_trans"])
        _pin_endpoints("eye_l_iris", "translate", IDLE_REST["eye_l_iris_trans"])
        _pin_endpoints("brow_r", "translate", IDLE_REST["brow_r_trans"])
        _pin_endpoints("brow_l", "translate", IDLE_REST["brow_l_trans"])
        _pin_endpoints("brow_r", "rotate", IDLE_REST["brow_r_rot"])
        _pin_endpoints("brow_l", "rotate", IDLE_REST["brow_l_rot"])

        # Smooth 3-stage close/open lid ramps around EVERY closed-eye window (idempotent!)
        for side in ("r", "l"):
            cl_keys = slots.get(f"eye_{side}_lid_closed", {}).get("attachment", [])
            windows = []
            cur_start = None
            for fr in cl_keys:
                if fr.get("name") and cur_start is None:
                    cur_start = fr["time"]
                elif not fr.get("name") and cur_start is not None:
                    windows.append((cur_start, fr["time"]))
                    cur_start = None
            if cur_start is not None:
                windows.append((cur_start, None))
            if windows:
                tr_sc = bones.get(f"eye_{side}_lid", {}).get("scale", [])
                tr_tr = bones.get(f"eye_{side}_lid", {}).get("translate", [])
                already_ramped = bool(tr_tr) and all(
                    any(abs(fr["time"] - c0) < 0.002 and abs(fr["y"] - 0.05) < 0.002 for fr in tr_sc)
                    for c0, _ in windows
                )
                if not already_ramped:
                    if tr_sc:
                        bt = [fr["time"] for fr in tr_sc]
                        bl = [fr["y"] for fr in tr_sc]
                    else:
                        bt, bl = [0.0, length], [0.94, 0.94]
                    lid_sc, lid_tr = _compose_lid_with_windows(bt, bl, windows, length, channel)
                    bones[f"eye_{side}_lid"] = {"scale": lid_sc, "translate": lid_tr}
                    _set_eye_slots(
                        slots,
                        closed_windows_r=windows if side == "r" else [
                            (a["time"], b["time"] if not b.get("name") else None)
                            for a, b in pairwise(slots.get("eye_r_lid_closed", {}).get("attachment", []))
                            if a.get("name")
                        ],
                        closed_windows_l=windows if side == "l" else [
                            (a["time"], b["time"] if not b.get("name") else None)
                            for a, b in pairwise(slots.get("eye_l_lid_closed", {}).get("attachment", []))
                            if a.get("name")
                        ],
                        length=length,
                    )
            else:
                # If a legacy closed-eye window was removed (e.g. card_wear_accuracy), clear stale lid dip
                if name in SYS1_CLOSED_WINDOW_OVERRIDES:
                    bones[f"eye_{side}_lid"] = {
                        "scale": channel(
                            [0.0, length * 0.28, length * 0.65, length],
                            [(1.0, 0.94), (0.97, 0.80), (0.97, 0.82), (1.0, 0.94)],
                            "scale",
                        ),
                        "translate": channel([0.0, length], [(0.0, 0.0), (0.0, 0.0)], "translate"),
                    }

        # Full-closure zero-stutter action_laugh scaling on native clips (matches _apply_face_beats!)
        mswaps = [(fr["time"], fr["name"]) for fr in slots.get("mouth_rig", {}).get("attachment", [])]
        mx0, my0 = IDLE_REST["mouth_trans"]
        mrot0 = IDLE_REST["mouth_rot"]
        msx0, msy0 = IDLE_REST["mouth_scale"]
        sc_pts = [(0.0, (msx0, msy0)), (length, (msx0, msy0))]
        tr_pts = [(0.0, (mx0, my0)), (length, (mx0, my0))]
        jaw_pts = [(0.0, (0.0, 0.0)), (length, (0.0, 0.0))]
        tr_meet = (mx0, round(my0 + 0.12, 4))
        for (t_prev, a_prev), (t_cur, a_cur) in pairwise(mswaps):
            if a_prev == a_cur or t_cur <= 0.005 or t_cur >= length - 0.005:
                continue
            if a_prev == "action_smile" and a_cur == "action_laugh":
                sc_pts.append((max(0.004, t_cur - 0.048), (msx0, msy0)))
                sc_pts.append((t_cur - 0.004, (0.91, 0.28)))
                sc_pts.append((t_cur, (0.87, 0.05)))
                sc_pts.append((min(length - 0.012, t_cur + 0.044), (0.85, 0.42)))
                sc_pts.append((min(length - 0.006, t_cur + 0.092), (0.83, 0.82)))
                tr_pts.append((max(0.004, t_cur - 0.048), (mx0, my0)))
                tr_pts.append((t_cur, tr_meet))
                tr_pts.append((min(length - 0.006, t_cur + 0.092), (mx0 + 0.08, my0 + 0.24)))
                jaw_pts.append((t_cur, (0.0, 0.0)))
                jaw_pts.append((min(length - 0.006, t_cur + 0.092), (0.06, -0.80)))
            elif a_prev == "action_laugh" and a_cur == "action_smile":
                sc_pts.append((max(0.004, t_cur - 0.105), (0.83, 0.82)))
                sc_pts.append((max(0.008, t_cur - 0.048), (0.87, 0.36)))
                sc_pts.append((t_cur - 0.004, (0.91, 0.05)))
                sc_pts.append((t_cur, (0.91, 0.28)))
                sc_pts.append((min(length - 0.004, t_cur + 0.080), (msx0, msy0)))
                tr_pts.append((max(0.004, t_cur - 0.105), (mx0 + 0.08, my0 + 0.24)))
                tr_pts.append((t_cur - 0.004, tr_meet))
                tr_pts.append((t_cur, tr_meet))
                tr_pts.append((min(length - 0.004, t_cur + 0.080), (mx0, my0)))
                jaw_pts.append((max(0.004, t_cur - 0.105), (0.06, -0.80)))
                jaw_pts.append((t_cur - 0.004, (0.0, 0.0)))
                jaw_pts.append((t_cur, (0.0, 0.0)))
        bones["mouth_rig"] = {
            "translate": _dedup_channel([p[0] for p in tr_pts], [p[1] for p in tr_pts], "translate", channel),
            "rotate": channel([0, length], [mrot0, mrot0], "rotate"),
            "scale": _dedup_channel([p[0] for p in sc_pts], [p[1] for p in sc_pts], "scale", channel),
        }
        bones["action_jaw"] = {
            "translate": _dedup_channel([p[0] for p in jaw_pts], [p[1] for p in jaw_pts], "translate", channel)
        }
    else:
        # relaxed_loop: smooth cozy wink (1.08..1.44) + natural blink (2.65..2.75)
        for side, wins in (("r", [(1.08, 1.44), (2.65, 2.75)]), ("l", [(2.65, 2.75)])):
            lid_sc, lid_tr = _compose_lid_with_windows(
                [0.0, 1.60, length], [0.95, 0.96, 0.95], wins, length, channel
            )
            bones[f"eye_{side}_lid"] = {"scale": lid_sc, "translate": lid_tr}
        bones["mouth_rig"] = {
            "translate": channel([0, 1.6, length], [(0.0, 0.45), (0.25, 0.95), (0.0, 0.45)], "translate"),
            "rotate": channel([0, 1.6, length], [2.4, 3.6, 2.4], "rotate"),
            "scale": channel([0, 1.6, length], [(0.96, 0.95), (0.99, 0.99), (0.96, 0.95)], "scale"),
        }


def _align_rest_silhouette(rig, channel):
    """Eliminate 1-frame skirt/coat/tail/hair/head snaps entering or exiting ANY combat clip.

    1. Applies idle_loop's canonical turn9_frill + turn4_pleat skirt geometry (scale & translate)
       across all 86 non-idle clips so the skirt never shrinks 43% or jumps 26px.
    2. Shifts all 55 non-arm/non-face/non-vfx rest bone-channels (trunk, head, 16 hair/crown
       bones, 6 coat-tail bones, 6 ribbon bones, 5 tail bones, flask, shoe bow, star orbs) on
       all 83 returning clips by constant delta = idle_t0 - clip_end (including cubic Bezier
       handles), preserving 100% of authored curves & combo continuity while guaranteeing
       0.0 px / 0.0 deg rest jump on entry & exit. 100% idempotent (--check safe).
    """
    idle_bones = rig["animations"]["idle_loop"]["bones"]
    skip_prefixes = (
        "vfx_", "arm_", "hand_", "dagger_", "turn4_",
        "eye_", "brow_", "mouth_", "action_",
    )
    rest_targets = []
    for bn, ibd in sorted(idle_bones.items()):
        if bn.startswith(skip_prefixes):
            continue
        for ch, iks in sorted(ibd.items()):
            if (bn, ch) in (
                ("skirt_ruffles", "scale"),
                ("skirt_ruffles", "translate"),
                ("skirt_apron", "scale"),
            ):
                continue
            k0 = iks[0]
            if ch == "rotate":
                rest_targets.append((bn, ch, float(k0["value"])))
            elif ch in ("translate", "scale"):
                rest_targets.append((bn, ch, (float(k0["x"]), float(k0["y"]))))
    if not any(bn == "tail_1" and ch == "rotate" for bn, ch, _ in rest_targets):
        rest_targets.append(("tail_1", "rotate", 0.0))

    non_returning = {"idle_loop", "relaxed_loop", "low_health_loop", "die"}
    for name, clip in rig["animations"].items():
        if name == "idle_loop":
            continue
        length = _anim_length(clip)
        bs = clip.setdefault("bones", {})

        # Rule A: Canonical full skirt geometry matching idle_loop on all 86 non-idle clips
        bs.setdefault("skirt_ruffles", {})["scale"] = channel(
            [0.0, length], [(1.06, 1.76), (1.06, 1.76)], "scale"
        )
        bs["skirt_ruffles"]["translate"] = channel(
            [0.0, length], [(0.0, -26.0), (0.0, -26.0)], "translate"
        )
        bs.setdefault("skirt_apron", {})["scale"] = channel(
            [0.0, length], [(1.01, 1.35), (1.01, 1.35)], "scale"
        )

        if name in non_returning:
            continue

        # Rule B: Exact idle_loop t=0 rest alignment on all 83 returning clips
        for bn, ch, target in rest_targets:
            if name == "card_backflip_star" and bn in ("star_orb_left", "star_orb_right"):
                continue
            ks = bs.get(bn, {}).get(ch)
            if not ks:
                bs.setdefault(bn, {})[ch] = channel([0.0, length], [target, target], ch)
                continue
            if ch == "rotate":
                delta = target - float(ks[-1]["value"])
                if abs(delta) > 1e-4:
                    for fr in ks:
                        fr["value"] = round(float(fr["value"]) + delta, 4)
                        c = fr.get("curve")
                        if isinstance(c, list) and len(c) >= 4:
                            c[1] = round(float(c[1]) + delta, 6)
                            c[3] = round(float(c[3]) + delta, 6)
            elif ch == "translate":
                dx = target[0] - float(ks[-1]["x"])
                dy = target[1] - float(ks[-1]["y"])
                if abs(dx) > 1e-4 or abs(dy) > 1e-4:
                    for fr in ks:
                        fr["x"] = round(float(fr["x"]) + dx, 4)
                        fr["y"] = round(float(fr["y"]) + dy, 4)
                        c = fr.get("curve")
                        if isinstance(c, list) and len(c) >= 8:
                            c[1] = round(float(c[1]) + dx, 6)
                            c[3] = round(float(c[3]) + dx, 6)
                            c[5] = round(float(c[5]) + dy, 6)
                            c[7] = round(float(c[7]) + dy, 6)
            elif ch == "scale":
                ex, ey = float(ks[-1]["x"]), float(ks[-1]["y"])
                if abs(ex) > 1e-5 and abs(ey) > 1e-5:
                    rx = target[0] / ex
                    ry = target[1] / ey
                    if abs(rx - 1.0) > 1e-4 or abs(ry - 1.0) > 1e-4:
                        for fr in ks:
                            fr["x"] = round(float(fr["x"]) * rx, 4)
                            fr["y"] = round(float(fr["y"]) * ry, 4)
                            c = fr.get("curve")
                            if isinstance(c, list) and len(c) >= 8:
                                c[1] = round(float(c[1]) * rx, 6)
                                c[3] = round(float(c[3]) * rx, 6)
                                c[5] = round(float(c[5]) * ry, 6)
                                c[7] = round(float(c[7]) * ry, 6)

        # Soften hurt's 0.36-frame body_root teleport & post-hitstop overshoot curves
        if name == "hurt":
            br = bs.get("body_root", {}).get("translate", [])
            if br and isinstance(br[0].get("curve"), list) and abs(br[0]["curve"][0] - 0.006) < 0.001:
                br[0]["curve"] = [0.014, -18.0, 0.028, -34.0, 0.014, -22.0, 0.028, -24.0]
            if len(br) > 2 and isinstance(br[2].get("curve"), list) and abs(br[2]["curve"][0] - 0.0971) < 0.001:
                br[2]["curve"] = [0.102, -62.0, 0.120, -84.0, 0.102, -28.0, 0.120, -32.0]


def _bone_rot_range(bs, bn):
    ks = bs.get(bn, {}).get("rotate")
    if not ks:
        return 0.0
    vs = [float(k["value"]) for k in ks]
    return max(vs) - min(vs)


def _bone_tr_range(bs, bn):
    ks = bs.get(bn, {}).get("translate")
    if not ks:
        return 0.0
    xs = [float(k["x"]) for k in ks]
    ys = [float(k["y"]) for k in ks]
    return ((max(xs) - min(xs)) ** 2 + (max(ys) - min(ys)) ** 2) ** 0.5


def _lagged_rot_track(src_ks, target_rest, gain, lag_sec, length, channel, cap=None):
    """Derive a smooth, lagged secondary rotation channel with exact start/end rest match."""
    src_rest = float(src_ks[0]["value"])
    ts = [0.0]
    vals = [target_rest]
    for fr in src_ks[1:-1]:
        t = _clamp(float(fr["time"]) + lag_sec, 0.012, length - 0.012)
        d = (float(fr["value"]) - src_rest) * gain
        if cap is not None:
            d = _clamp(d, -cap, cap)
        ts.append(t)
        vals.append(round(target_rest + d, 4))
    ts.append(length)
    vals.append(target_rest)
    return _dedup_channel(ts, vals, "rotate", channel)


def _add_organic_followthrough(rig, channel):
    """Eliminate remaining marionette/puppet stiffness across all 83 returning combat clips.

    1. Unfreezes the 8/4 dead hair & crown bones (bangs, bun, ahoge, upper/lower back mane,
       mane tip) on the 8 Batch-4 Guard/Venom clips & 7 Wear/Brew clips using each clip's
       own authored hair-wave drivers with progressive tip lag (+18..44ms).
    2. Splits rigid neck=0 deg head turns on 47 older clips into leading neck (32%) +
       lagging head (74%, +20ms) for an organic chest->neck->head S-curve.
    3. Adds subtle weighted wrist & dagger follow-through (+22..28ms) on older clips whose
       wrists or visible daggers were welded rigid at 0.0 deg while forearms swung.
    4. Adds subtle anatomical shoulder-socket give (+/-3.5..5.0px) on older clips with
       pinned 0.0px shoulders, and smooths card_backflip's 3 jagged mid-air linear segments.
    100% deterministic & idempotent (--check safe); preserves all Batch-4 choreography.
    """
    idle_bones = rig["animations"]["idle_loop"]["bones"]
    non_returning = {"idle_loop", "relaxed_loop", "low_health_loop", "die"}
    b4_choreographed = {
        *attack_expression.CLIPS,
        "card_shiv", "card_dagger_throw", "card_flechettes", "card_pinpoint", "card_ricochet",
        "card_defend", "card_deflect", "card_hand_trick", "card_mirage", "card_untouchable",
        "card_backflip_star", "card_brew_deadly_poison", "card_brew_haze", "card_brew_poisoned_stab",
    }
    hair_follow_specs = (
        ("hair_back_c4", "hair_back_c3", 1.18, 0.030, 26.0),
        ("hair_back_u1", "hair_back_c1", 0.85, 0.020, 22.0),
        ("hair_back_u2", "hair_back_c2", 0.95, 0.038, 24.0),
        ("hair_lower_l1", "hair_back_c1", 0.78, 0.026, 22.0),
        ("hair_lower_l2", "hair_back_c2", 0.92, 0.044, 24.0),
        ("hair_bangs_front", "hair_side_lock_near_1", 0.56, 0.018, 12.0),
        ("hair_bun_r", "hair_side_lock_near_1", 0.65, 0.024, 14.0),
        ("ahoge", "hair_side_lock_near_1", 1.65, 0.034, 22.0),
    )

    for name, clip in rig["animations"].items():
        if name in non_returning:
            continue
        length = _anim_length(clip)
        bs = clip.setdefault("bones", {})
        sl = clip.get("slots", {})

        # 1. Unfreeze rigid hair/crown bones (brings Guard/Venom/Wear/Brew to 16/16 living hair!)
        for target_bn, driver_bn, gain, lag, cap in hair_follow_specs:
            if _bone_rot_range(bs, target_bn) < 0.5 and _bone_rot_range(bs, driver_bn) >= 1.5:
                src_ks = bs[driver_bn]["rotate"]
                rest_val = float(idle_bones[target_bn]["rotate"][0]["value"]) if target_bn in idle_bones and "rotate" in idle_bones[target_bn] else 0.0
                bs.setdefault(target_bn, {})["rotate"] = _lagged_rot_track(
                    src_ks, rest_val, gain, lag, length, channel, cap=cap
                )

        # 2. Unfreeze rigid neck=0 deg bobble-head hinge on 47 older clips (organic S-curve!)
        if _bone_rot_range(bs, "neck") < 0.5 and _bone_rot_range(bs, "head") >= 4.0:
            head_ks = bs["head"]["rotate"]
            if len(head_ks) >= 3:
                head_rest = float(head_ks[0]["value"])
                neck_rest = float(idle_bones["neck"]["rotate"][0]["value"])
                # Leading neck takes 32% of head rotation at original timing
                n_ts = [float(fr["time"]) for fr in head_ks]
                n_vals = [
                    neck_rest if (i == 0 or i == len(head_ks) - 1)
                    else round(neck_rest + _clamp((float(fr["value"]) - head_rest) * 0.32, -9.0, 9.0), 4)
                    for i, fr in enumerate(head_ks)
                ]
                bs.setdefault("neck", {})["rotate"] = _dedup_channel(n_ts, n_vals, "rotate", channel)
                # Lagging head keeps 74% delayed +20ms so neck smoothly leads head
                bs["head"]["rotate"] = _lagged_rot_track(
                    head_ks, head_rest, 0.74, 0.020, length, channel
                )

        # 3 & 4. Older non-Batch-4 clips: unfreeze rigid wrists/daggers & pinned brass-brad shoulders
        if name not in b4_choreographed:
            for side in ("r", "l"):
                fa_bn = f"arm_{side}_forearm"
                ha_bn = f"hand_{side}"
                dg_bn = f"dagger_{side}"
                up_bn = f"arm_{side}_upper"
                fa_rng = _bone_rot_range(bs, fa_bn)

                # Unfreeze rigid wrists (hurt, card_backflip)
                if _bone_rot_range(bs, ha_bn) < 0.5 and fa_rng >= 8.0:
                    ha_ks = bs.get(ha_bn, {}).get("rotate")
                    ha_rest = float(ha_ks[0]["value"]) if ha_ks else 0.0
                    bs.setdefault(ha_bn, {})["rotate"] = _lagged_rot_track(
                        bs[fa_bn]["rotate"], ha_rest, 0.34, 0.022, length, channel, cap=14.0
                    )

                # Unfreeze welded-rigid visible daggers
                dg_att = sl.get(dg_bn, {}).get("attachment", [])
                dg_hidden = any(fr.get("name") is None for fr in dg_att)
                if (not dg_hidden) and _bone_rot_range(bs, dg_bn) < 0.5 and fa_rng >= 8.0:
                    dg_ks = bs.get(dg_bn, {}).get("rotate")
                    dg_rest = float(dg_ks[0]["value"]) if dg_ks else 0.0
                    bs.setdefault(dg_bn, {})["rotate"] = _lagged_rot_track(
                        bs[fa_bn]["rotate"], dg_rest, 0.28, 0.028, length, channel, cap=11.0
                    )

                # Subtle anatomical shoulder-socket give on pinned 0.0px shoulders
                if _bone_tr_range(bs, up_bn) < 0.5 and _bone_rot_range(bs, up_bn) >= 12.0:
                    up_ks = bs[up_bn]["rotate"]
                    if len(up_ks) >= 3:
                        u_rest = float(up_ks[0]["value"])
                        gx, cx = (0.08, 3.5) if side == "r" else (0.10, 5.0)
                        gy, cy = (0.05, 3.0) if side == "r" else (0.06, 4.0)
                        s_ts = [float(fr["time"]) for fr in up_ks]
                        s_vals = []
                        for i, fr in enumerate(up_ks):
                            if i == 0 or i == len(up_ks) - 1:
                                s_vals.append((0.0, 0.0))
                            else:
                                d = float(fr["value"]) - u_rest
                                s_vals.append((
                                    round(_clamp(d * gx, -cx, cx), 4),
                                    round(_clamp(abs(d) * gy, 0.0, cy), 4),
                                ))
                        bs.setdefault(up_bn, {})["translate"] = _dedup_channel(
                            s_ts, s_vals, "translate", channel
                        )

        # Smooth card_backflip's 3 jagged mid-air linear body_root segments into a fluid arc
        if name == "card_backflip":
            br = bs.get("body_root", {}).get("translate", [])
            if br and any("curve" not in fr for fr in br[:-1]):
                bs["body_root"]["translate"] = channel(
                    [float(fr["time"]) for fr in br],
                    [(float(fr["x"]), float(fr["y"])) for fr in br],
                    "translate",
                )


def apply(rig, channel, signal):
    """Unify all 87 animations onto continuous 60-240 FPS System 1 face + crown."""
    _apply_idle_loop(rig, channel)
    idle_draw_order = deepcopy(rig["animations"]["idle_loop"]["drawOrder"])

    _apply_core_five(rig, channel, idle_draw_order)
    _apply_shiv_family(rig, channel, idle_draw_order)
    _apply_guard_family(rig, channel, idle_draw_order)
    _apply_backflip_star(rig, channel, idle_draw_order)
    _apply_venom_trio(rig, channel, idle_draw_order)

    for name, (length, cues) in NATIVE_EXPR_CUES.items():
        _apply_native_expr_clip(rig, name, length, cues, channel, idle_draw_order)

    for name in SYS1_NATIVE_CLIPS:
        _polish_sys1_native_clip(rig, name, channel, idle_draw_order)

    # Align canonical skirt geometry (all 86 non-idle clips) and all 58 non-arm/non-face
    # idle_loop rest bone-channels (trunk, head, hair, crown, coat, ribbons, tail, skirt, orbs)
    # across all 83 returning clips so entering & exiting ANY action has 0.0px / 0.0deg
    # head, hair, skirt, coat-tail, or cat-tail twitch! 100% deterministic & idempotent.
    _align_rest_silhouette(rig, channel)
    _add_organic_followthrough(rig, channel)

    covered = (
        {"idle_loop"}
        | set(attack_expression.CLIPS)
        | {"card_shiv", "card_dagger_throw", "card_flechettes", "card_pinpoint", "card_ricochet"}
        | {"card_defend", "card_deflect", "card_hand_trick", "card_mirage", "card_untouchable"}
        | {"card_backflip_star"}
        | {"card_brew_deadly_poison", "card_brew_haze", "card_brew_poisoned_stab"}
        | set(NATIVE_EXPR_CUES)
        | set(SYS1_NATIVE_CLIPS)
    )
    missing = set(rig["animations"]) - covered
    if missing:
        raise ValueError(f"Unclassified animations in unified_face: {sorted(missing)}")
