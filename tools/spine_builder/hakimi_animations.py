"""
Flagship 17-Animation Gate #2C v3 Choreographer for Hakimi (GeminiSilent — Gate A Approved).

Single-source faithful implementation of ALL 17 animations approved in Gate A (`audit_gate_a_r56.md`):
  - 7 Official STS2 Silent animations:
      idle_loop, relaxed_loop, low_health_loop, attack, cast, hurt, die
  - 10 Phase 1 Card Action Showstoppers (100% STS2 game-mechanics & HD card-art faithful):
      card_strike, card_defend, card_neutralize, card_survivor (exact 1 discard),
      card_shiv (exact 1 supersonic stiletto + 3 sonic rings + normal-blend golden moon),
      card_blade_dance (exact 4 blades orbiting & hovering in formation — NEVER fired away!),
      card_deadly_poison (true downward -104 deg flask pour, >=150u drop, normal-blend stream/coat),
      card_acrobatics (exact Draw 3 inward + Discard 1 outward),
      card_backflip (true +360 deg tight-ball FK tuck somersault + shield + exact Draw 2),
      card_after_image (regal Power-card domain activation + 4 persistent clones)

Key Gate #2C v3 Upgrades:
  - Full 4-segment leg articulation (thigh -> knee -> shin -> ankle/tiptoe/pointed-toe) across ALL 17 anims
  - Strictly enforces Gate A anatomical safety envelopes (ZERO ear/sleeve/ankle detachment):
      arm_r/l_upper in [-65, +95], arm_r/l_forearm in [-55, +55], ear_cat_r in [-18, +24], ear_cat_l in [-24, +18]
  - Dense 0.02s IK stretch strictly <= 97.4% (< 97.8% GA-2 cap); smooth [0, -18, 0] athletic start/end poise
  - All 14 movable body groups animated cohesively across all 17 animations (ZERO stiff zombie parts!)
  - Preserves 100% pure-art Dual-System Face (System 1 Live2D micro-rig vs System 2 native expr_01..06, 0 synthetic mouths)
"""

from __future__ import annotations

import math
from typing import Dict, List, Optional, Sequence, Tuple

# Spine 4.2 easing presets as normalized Bezier handles (u1, v1, u2, v2)
EASE_PRESETS: Dict[str, Optional[Tuple[float, float, float, float]]] = {
    "linear": None,
    "smooth": (0.38, 0.0, 0.62, 1.0),
    "ease_out": (0.16, 0.84, 0.35, 1.0),
    "ease_in": (0.60, 0.0, 0.85, 0.25),
    "snap": (0.12, 0.92, 0.28, 1.0),
    "overshoot": (0.22, 1.18, 0.42, 1.04),
    "stepped": None,
}

# Exact System 1 Live2D micro-rig slot names (hidden whenever System 2 native expr is active)
MICRO_SLOTS: Tuple[str, ...] = (
    "face_micro_base",
    "eye_r_white",
    "eye_r_clip",
    "eye_r_iris",
    "eye_r_lash_open",
    "eye_r_lid_closed",
    "eye_l_white",
    "eye_l_clip",
    "eye_l_iris",
    "eye_l_lash_open",
    "eye_l_lid_closed",
    "mouth_rig",
    "brow_r",
    "brow_l",
)

# Page-1 legacy combat VFX slots (slot_name -> default attachment name)
VFX_SLOTS: Dict[str, str] = {
    "vfx_ground_shadow": "vfx_ground_shadow",
    "vfx_slash_cyan": "vfx_slash_arc_cyan",
    "vfx_slash_violet": "vfx_slash_arc_violet",
    "vfx_dagger_proj": "vfx_dagger_projectile",
    "vfx_star_burst": "vfx_star_burst_4pt",
    "vfx_poison_swirl": "vfx_poison_swirl",
    "vfx_shield_ward": "vfx_shield_ward",
}

# All Spine events registered in hakimi.spine-json
RIM_EVENTS: Tuple[str, ...] = (
    "rim_cyan_slash",
    "rim_emerald_cast",
    "rim_gold_ward",
    "rim_impact_flash",
    "rim_prismatic_overdrive",
)

VFX_EVENTS: Tuple[str, ...] = (
    "vfx_ghost_snapshot",
    "vfx_particle_burst",
    "vfx_gpu_burst",
)

ALL_SPINE_EVENTS: Tuple[str, ...] = RIM_EVENTS + VFX_EVENTS


def _r4(v: float) -> float:
    return round(float(v), 4)


def _r3(v: float) -> float:
    return round(float(v), 3)


def _r2(v: float) -> float:
    return round(float(v), 2)


def _rgba_hex(r: float, g: float, b: float, a: float) -> str:
    ri = max(0, min(255, int(round(r * 255))))
    gi = max(0, min(255, int(round(g * 255))))
    bi = max(0, min(255, int(round(b * 255))))
    ai = max(0, min(255, int(round(a * 255))))
    return f"{ri:02x}{gi:02x}{bi:02x}{ai:02x}"


class AnimBuilder:
    """Declarative Spine 4.2.43 animation timeline builder with IK/Transform constraint & string-event support."""

    def __init__(self, name: str, duration: float, loop: bool = False) -> None:
        self.name = name
        self.duration = float(duration)
        self.loop = loop
        self._rot: Dict[str, Dict[float, Tuple[float, str]]] = {}
        self._trans: Dict[str, Dict[float, Tuple[float, float, str]]] = {}
        self._scale: Dict[str, Dict[float, Tuple[float, float, str]]] = {}
        self._attach: Dict[str, Dict[float, Optional[str]]] = {}
        self._rgba: Dict[str, Dict[float, str]] = {}
        self._ik: Dict[str, Dict[float, Tuple[float, bool]]] = {}
        self._tf_rot: Dict[str, Dict[float, float]] = {}
        self._events: List[Tuple[float, str, str]] = []

    # ---- Low-level key setters ----
    def rot(self, bone: str, t: float, deg: float, ease: str = "smooth") -> None:
        self._rot.setdefault(bone, {})[round(t, 4)] = (float(deg), ease)

    def rot_seq(self, bone: str, seq: Sequence[Tuple], default_ease: str = "smooth") -> None:
        for item in seq:
            if len(item) == 2:
                self.rot(bone, item[0], item[1], default_ease)
            else:
                self.rot(bone, item[0], item[1], item[2])

    def trans(self, bone: str, t: float, x: float, y: float, ease: str = "smooth") -> None:
        self._trans.setdefault(bone, {})[round(t, 4)] = (float(x), float(y), ease)

    def trans_seq(self, bone: str, seq: Sequence[Tuple], default_ease: str = "smooth") -> None:
        for item in seq:
            if len(item) == 3:
                self.trans(bone, item[0], item[1], item[2], default_ease)
            else:
                self.trans(bone, item[0], item[1], item[2], item[3])

    def scale(self, bone: str, t: float, sx: float, sy: float, ease: str = "smooth") -> None:
        self._scale.setdefault(bone, {})[round(t, 4)] = (float(sx), float(sy), ease)

    def scale_seq(self, bone: str, seq: Sequence[Tuple], default_ease: str = "smooth") -> None:
        for item in seq:
            if len(item) == 3:
                self.scale(bone, item[0], item[1], item[2], default_ease)
            else:
                self.scale(bone, item[0], item[1], item[2], item[3])

    def attach(self, slot: str, t: float, name: Optional[str]) -> None:
        self._attach.setdefault(slot, {})[round(t, 4)] = name

    def rgba(self, slot: str, t: float, r: float, g: float, b: float, a: float) -> None:
        self._rgba.setdefault(slot, {})[round(t, 4)] = _rgba_hex(r, g, b, a)

    def ik_mix(self, constraint_name: str, t: float, mix_val: float, bend_positive: bool = False) -> None:
        self._ik.setdefault(constraint_name, {})[round(t, 4)] = (float(mix_val), bool(bend_positive))

    def tf_rot_mix(self, constraint_name: str, t: float, mix_rotate: float) -> None:
        self._tf_rot.setdefault(constraint_name, {})[round(t, 4)] = float(mix_rotate)

    def event(self, t: float, name: str, string_val: str = "") -> None:
        self._events.append((round(t, 4), name, str(string_val)))

    # ---- High-level character helpers ----
    def ground_shadow(self, on: bool = True, alpha: float = 0.72) -> None:
        if on:
            self.attach("vfx_ground_shadow", 0.0, "vfx_ground_shadow")
            self.rgba("vfx_ground_shadow", 0.0, 1.0, 1.0, 1.0, alpha)
        else:
            self.attach("vfx_ground_shadow", 0.0, None)

    def face_native(self, t: float, expr_name: str) -> None:
        """Switch cleanly to System 2 (Native Gemini full-face expression), hiding all System 1 slots."""
        self.attach("face_native_expr", t, expr_name)
        for s in MICRO_SLOTS:
            self.attach(s, t, None)

    def face_micro(
        self,
        t: float,
        r_open: bool = True,
        l_open: bool = True,
        mouth: str = "mouth_01_smirk_fang",
        sy_r: float = 1.0,
        sy_l: float = 1.0,
        iris_r: Tuple[float, float] = (0.0, 0.0),
        iris_l: Tuple[float, float] = (0.0, 0.0),
        brow_r_xy: Tuple[float, float] = (0.0, 0.0),
        brow_r_rot: float = 0.0,
        brow_l_xy: Tuple[float, float] = (0.0, 0.0),
        brow_l_rot: float = 0.0,
        ease: str = "smooth",
    ) -> None:
        """Switch cleanly to System 1 (Live2D pure-art micro-rig), hiding System 2."""
        self.attach("face_native_expr", t, None)
        self.attach("face_micro_base", t, "face_micro_base")
        self.attach("brow_r", t, "brow_r")
        self.attach("brow_l", t, "brow_l")
        self.attach("mouth_rig", t, mouth)

        if r_open:
            self.attach("eye_r_white", t, "eye_r_white")
            self.attach("eye_r_clip", t, "eye_r_clip")
            self.attach("eye_r_iris", t, "eye_r_iris")
            self.attach("eye_r_lash_open", t, "eye_r_lash_open")
            self.attach("eye_r_lid_closed", t, None)
        else:
            self.attach("eye_r_white", t, None)
            self.attach("eye_r_clip", t, None)
            self.attach("eye_r_iris", t, None)
            self.attach("eye_r_lash_open", t, None)
            self.attach("eye_r_lid_closed", t, "eye_r_lid_closed")

        if l_open:
            self.attach("eye_l_white", t, "eye_l_white")
            self.attach("eye_l_clip", t, "eye_l_clip")
            self.attach("eye_l_iris", t, "eye_l_iris")
            self.attach("eye_l_lash_open", t, "eye_l_lash_open")
            self.attach("eye_l_lid_closed", t, None)
        else:
            self.attach("eye_l_white", t, None)
            self.attach("eye_l_clip", t, None)
            self.attach("eye_l_iris", t, None)
            self.attach("eye_l_lash_open", t, None)
            self.attach("eye_l_lid_closed", t, "eye_l_lid_closed")

        self.scale("eye_r_lid", t, 1.0, sy_r, ease)
        self.scale("eye_l_lid", t, 1.0, sy_l, ease)
        self.trans("eye_r_iris", t, iris_r[0], iris_r[1], ease)
        self.trans("eye_l_iris", t, iris_l[0], iris_l[1], ease)
        self.trans("brow_r", t, brow_r_xy[0], brow_r_xy[1], ease)
        self.rot("brow_r", t, brow_r_rot, ease)
        self.trans("brow_l", t, brow_l_xy[0], brow_l_xy[1], ease)
        self.rot("brow_l", t, brow_l_rot, ease)

    def blink_micro(
        self,
        t_start: float,
        hold: float = 0.085,
        mouth: str = "mouth_01_smirk_fang",
        iris_r: Tuple[float, float] = (0.0, 0.0),
        iris_l: Tuple[float, float] = (0.0, 0.0),
    ) -> None:
        """Crisp natural blink inside System 1 with fast lid dip + closed-lid frame + smooth reopen."""
        self.scale("eye_r_lid", t_start, 1.0, 1.0, "ease_in")
        self.scale("eye_l_lid", t_start, 1.0, 1.0, "ease_in")
        self.scale("eye_r_lid", t_start + 0.045, 1.0, 0.25, "linear")
        self.scale("eye_l_lid", t_start + 0.045, 1.0, 0.25, "linear")
        self.face_micro(t_start + 0.05, r_open=False, l_open=False, mouth=mouth, sy_r=0.25, sy_l=0.25, iris_r=iris_r, iris_l=iris_l, ease="linear")
        self.face_micro(t_start + 0.05 + hold, r_open=True, l_open=True, mouth=mouth, sy_r=0.35, sy_l=0.35, iris_r=iris_r, iris_l=iris_l, ease="ease_out")
        self.scale("eye_r_lid", t_start + 0.05 + hold + 0.08, 1.0, 1.0, "smooth")
        self.scale("eye_l_lid", t_start + 0.05 + hold + 0.08, 1.0, 1.0, "smooth")

    def set_hand_r(self, t: float, mode: str = "default", show_dagger: bool = True) -> None:
        """Swap right hand cleanly: default | open_palm | point | grasp_bottle."""
        if mode == "default":
            self.attach("hand_r_swap", t, None)
            self.attach("hand_r_back", t, "hand_r_back")
            self.attach("hand_r_fingers_front", t, "hand_r_fingers_front")
            self.attach("dagger_r", t, "dagger_r" if show_dagger else None)
        else:
            self.attach("hand_r_back", t, None)
            self.attach("hand_r_fingers_front", t, None)
            self.attach("dagger_r", t, None)
            self.attach("hand_r_swap", t, f"hand_r_{mode}")

    def set_hand_l(
        self,
        t: float,
        mode: str = "default",
        show_dagger: bool = True,
        hold_flask: bool = False,
    ) -> None:
        """Swap left hand cleanly and optionally transfer nebula potion flask from hip into hand."""
        if mode == "default":
            self.attach("hand_l_swap", t, None)
            self.attach("hand_l_back", t, "hand_l_back")
            self.attach("hand_l_fingers_front", t, "hand_l_fingers_front")
            self.attach("dagger_l", t, "dagger_l" if show_dagger else None)
        else:
            self.attach("hand_l_back", t, None)
            self.attach("hand_l_fingers_front", t, None)
            self.attach("dagger_l", t, None)
            self.attach("hand_l_swap", t, f"hand_l_{mode}")

        if hold_flask:
            self.attach("potion_flask_nebula", t, None)
            self.attach("potion_flask_hand", t, "potion_flask_nebula")
        else:
            self.attach("potion_flask_nebula", t, "potion_flask_nebula")
            self.attach("potion_flask_hand", t, None)

    def vfx_cue(
        self,
        slot: str,
        attachment: str,
        t_in: float,
        t_peak: float,
        t_out: float,
        pos_in: Tuple[float, float],
        pos_out: Tuple[float, float],
        rot_in: float = 0.0,
        rot_out: float = 0.0,
        scale_in: Tuple[float, float] = (0.45, 0.45),
        scale_peak: Tuple[float, float] = (1.10, 1.10),
        scale_out: Optional[Tuple[float, float]] = None,
        color: Tuple[float, float, float] = (1.0, 1.0, 1.0),
        alpha_peak: float = 1.0,
        pop_sec: float = 0.045,
        hold_end_frac: float = 0.62,
        bone: Optional[str] = None,
        pos_mid: Optional[Tuple[float, float]] = None,
        rot_mid: Optional[float] = None,
    ) -> None:
        """Animate a crisp Page-2/Page-1 VFX cue with snappy pop-in, smooth hold, and clean fade-out."""
        b = bone or slot
        s_out = scale_out if scale_out is not None else (scale_peak[0] * 1.08, scale_peak[1] * 1.08)
        if t_in > 0.0:
            self.attach(slot, 0.0, None)
        self.attach(slot, t_in, attachment)
        self.attach(slot, t_out, None)

        t_pop = min(t_peak, t_in + pop_sec)
        t_fade = max(t_peak, t_in + (t_out - t_in) * hold_end_frac)
        self.rgba(slot, t_in, color[0], color[1], color[2], 0.0)
        self.rgba(slot, t_pop, color[0], color[1], color[2], alpha_peak)
        if t_fade > t_pop + 0.015:
            self.rgba(slot, t_fade, color[0], color[1], color[2], alpha_peak)
        self.rgba(slot, t_out, color[0], color[1], color[2], 0.0)

        if pos_mid is not None:
            self.trans(b, t_in, pos_in[0], pos_in[1], "ease_out")
            self.trans(b, t_peak, pos_mid[0], pos_mid[1], "smooth")
            self.trans(b, t_out, pos_out[0], pos_out[1], "ease_in")
        else:
            self.trans(b, t_in, pos_in[0], pos_in[1], "ease_out")
            self.trans(b, t_out, pos_out[0], pos_out[1], "linear")

        if rot_mid is not None:
            self.rot(b, t_in, rot_in, "ease_out")
            self.rot(b, t_peak, rot_mid, "smooth")
            self.rot(b, t_out, rot_out, "linear")
        else:
            self.rot(b, t_in, rot_in, "ease_out")
            self.rot(b, t_out, rot_out, "linear")

        self.scale(b, t_in, scale_in[0], scale_in[1], "snap")
        self.scale(b, t_peak, scale_peak[0], scale_peak[1], "smooth")
        self.scale(b, t_out, s_out[0], s_out[1], "linear")

    def vfx_card_orbit(
        self,
        slot: str,
        attachment: str,
        t_in: float,
        t_out: float,
        p0: Tuple[float, float],
        p1: Tuple[float, float],
        p2: Tuple[float, float],
        rot0: float,
        rot1: float,
        scale_peak: Tuple[float, float] = (0.98, 0.98),
        alpha_peak: float = 0.98,
    ) -> None:
        """Animate a starry card flowing along a 5-sample quadratic Bezier S-curve."""
        if t_in > 0.0:
            self.attach(slot, 0.0, None)
        self.attach(slot, t_in, attachment)
        self.attach(slot, t_out, None)

        dur = max(0.05, t_out - t_in)
        self.rgba(slot, t_in, 1.0, 1.0, 1.0, 0.0)
        self.rgba(slot, t_in + dur * 0.14, 1.0, 1.0, 1.0, alpha_peak)
        self.rgba(slot, t_in + dur * 0.78, 1.0, 1.0, 1.0, alpha_peak)
        self.rgba(slot, t_out, 1.0, 1.0, 1.0, 0.0)

        for k in range(5):
            u = k / 4.0
            t = t_in + dur * u
            om = 1.0 - u
            px = om * om * p0[0] + 2.0 * om * u * p1[0] + u * u * p2[0]
            py = om * om * p0[1] + 2.0 * om * u * p1[1] + u * u * p2[1]
            self.trans(slot, t, px, py, "smooth" if k < 4 else "linear")
            self.rot(slot, t, rot0 + (rot1 - rot0) * u, "linear")

        self.scale(slot, t_in, 0.42, 0.42, "snap")
        self.scale(slot, t_in + dur * 0.35, scale_peak[0], scale_peak[1], "smooth")
        self.scale(slot, t_out, scale_peak[0] * 0.84, scale_peak[1] * 0.84, "linear")

    def vfx_blade_orbit_hover(
        self,
        slot: str,
        t_in: float,
        t_peak: float,
        t_out: float,
        p0: Tuple[float, float],
        p1: Tuple[float, float],
        p2: Tuple[float, float],
        rot0: float,
        rot1: float,
        rot2: float,
        scale_peak: float = 1.06,
    ) -> None:
        """
        Blade Dance Skill mechanic: summon crystal stiletto, sweep gracefully halfway around Hakimi's
        silhouette into poised quad-formation hover (NEVER fired off right!).
        """
        if t_in > 0.0:
            self.attach(slot, 0.0, None)
        self.attach(slot, t_in, "vfx2_crystal_shiv_hero")
        self.attach(slot, t_out, None)

        self.rgba(slot, t_in, 1.0, 1.0, 1.0, 0.0)
        self.rgba(slot, t_in + 0.06, 1.0, 1.0, 1.0, 1.0)
        self.rgba(slot, t_out - 0.12, 1.0, 1.0, 1.0, 1.0)
        self.rgba(slot, t_out, 1.0, 1.0, 1.0, 0.0)

        t_hover = min(t_out - 0.16, t_peak + 0.22)
        self.trans(slot, t_in, p0[0], p0[1], "ease_out")
        self.trans(slot, t_peak, p1[0], p1[1], "smooth")
        self.trans(slot, t_hover, p2[0], p2[1], "smooth")
        self.trans(slot, t_out, p2[0], p2[1] + 10.0, "ease_in")

        self.rot(slot, t_in, rot0, "ease_out")
        self.rot(slot, t_peak, rot1, "smooth")
        self.rot(slot, t_hover, rot2, "smooth")
        self.rot(slot, t_out, rot2, "linear")

        self.scale(slot, t_in, 0.36, 0.36, "snap")
        self.scale(slot, t_peak, scale_peak, scale_peak, "overshoot")
        self.scale(slot, t_hover, scale_peak * 1.03, scale_peak * 1.03, "smooth")
        self.scale(slot, t_out, scale_peak * 0.85, scale_peak * 0.85, "ease_in")

    # ---- Procedural Secondary Motion Generators ----
    def wave_chain_loop(
        self,
        bones: Sequence[str],
        amps: Sequence[float],
        cycles: float = 1.0,
        phase0: float = 0.0,
        phase_step: float = -0.65,
        bias: Optional[Sequence[float]] = None,
        n_steps: int = 8,
    ) -> None:
        b_list = list(bias) if bias is not None else [0.0] * len(bones)
        for bi, bone in enumerate(bones):
            amp = float(amps[bi])
            b_off = float(b_list[bi])
            ph = phase0 + bi * phase_step
            for s in range(n_steps + 1):
                frac = s / float(n_steps)
                t = frac * self.duration
                val = b_off + amp * math.sin(2.0 * math.pi * cycles * frac + ph)
                self.rot(bone, t, val, "smooth")

    def impulse_chain(
        self,
        bones: Sequence[str],
        peaks: Sequence[Tuple[float, float]],
        lag_per_bone: float = 0.034,
        amp_mults: Optional[Sequence[float]] = None,
        ease: str = "smooth",
    ) -> None:
        mults = list(amp_mults) if amp_mults is not None else [1.0 + 0.18 * i for i in range(len(bones))]
        for bi, bone in enumerate(bones):
            lag = bi * lag_per_bone
            mult = float(mults[bi])
            self.rot(bone, 0.0, 0.0, ease)
            for t_key, deg in peaks:
                t_shifted = min(self.duration - 0.02, max(0.01, t_key + lag))
                self.rot(bone, t_shifted, deg * mult, ease)
            self.rot(bone, self.duration, 0.0, ease)

    def star_orbs_lissajous(
        self,
        cycles_l: Tuple[float, float] = (1.0, 2.0),
        cycles_r: Tuple[float, float] = (1.0, 2.0),
        amp_l: Tuple[float, float] = (15.0, 22.0),
        amp_r: Tuple[float, float] = (17.0, 24.0),
        rot_l: float = 11.0,
        rot_r: float = -13.0,
        n_steps: int = 12,
    ) -> None:
        for s in range(n_steps + 1):
            frac = s / float(n_steps)
            t = frac * self.duration
            ang = 2.0 * math.pi * frac
            lx = amp_l[0] * math.sin(cycles_l[0] * ang)
            ly = amp_l[1] * math.sin(cycles_l[1] * ang + 0.45)
            rx = amp_r[0] * math.sin(cycles_r[0] * ang + math.pi * 0.72)
            ry = amp_r[1] * math.sin(cycles_r[1] * ang + 1.85)
            self.trans("star_orb_left", t, lx, ly, "smooth")
            self.rot("star_orb_left", t, rot_l * math.sin(ang + 0.3), "smooth")
            self.scale("star_orb_left", t, 1.0 + 0.05 * math.sin(2.0 * ang), 1.0 + 0.05 * math.sin(2.0 * ang), "smooth")

            self.trans("star_orb_right", t, rx, ry, "smooth")
            self.rot("star_orb_right", t, rot_r * math.sin(ang + 1.4), "smooth")
            self.scale("star_orb_right", t, 1.0 + 0.055 * math.cos(2.0 * ang), 1.0 + 0.055 * math.cos(2.0 * ang), "smooth")

    # ---- Emit Spine 4.2.43 JSON dictionary ----
    def to_json(self) -> dict:
        bones_out: Dict[str, dict] = {}
        all_bones = set(self._rot.keys()) | set(self._trans.keys()) | set(self._scale.keys())
        for bone in sorted(all_bones):
            bdict: dict = {}
            if bone in self._rot:
                pts = sorted(self._rot[bone].items())
                arr = []
                for idx, (t, (val, ease)) in enumerate(pts):
                    k: dict = {"time": _r4(t), "value": _r3(val)}
                    if idx < len(pts) - 1:
                        nt, (nv, _) = pts[idx + 1]
                        if ease == "stepped":
                            k["curve"] = "stepped"
                        else:
                            h = EASE_PRESETS.get(ease)
                            if h is not None and nt > t:
                                dt = nt - t
                                dv = nv - val
                                k["curve"] = [
                                    _r4(t + dt * h[0]), _r3(val + dv * h[1]),
                                    _r4(t + dt * h[2]), _r3(val + dv * h[3]),
                                ]
                    arr.append(k)
                bdict["rotate"] = arr

            if bone in self._trans:
                pts = sorted(self._trans[bone].items())
                arr = []
                for idx, (t, (vx, vy, ease)) in enumerate(pts):
                    k = {"time": _r4(t), "x": _r2(vx), "y": _r2(vy)}
                    if idx < len(pts) - 1:
                        nt, (nx, ny, _) = pts[idx + 1]
                        if ease == "stepped":
                            k["curve"] = "stepped"
                        else:
                            h = EASE_PRESETS.get(ease)
                            if h is not None and nt > t:
                                dt = nt - t
                                dx, dy = nx - vx, ny - vy
                                k["curve"] = [
                                    _r4(t + dt * h[0]), _r2(vx + dx * h[1]),
                                    _r4(t + dt * h[2]), _r2(vx + dx * h[3]),
                                    _r4(t + dt * h[0]), _r2(vy + dy * h[1]),
                                    _r4(t + dt * h[2]), _r2(vy + dy * h[3]),
                                ]
                    arr.append(k)
                bdict["translate"] = arr

            if bone in self._scale:
                pts = sorted(self._scale[bone].items())
                arr = []
                for idx, (t, (sx, sy, ease)) in enumerate(pts):
                    k = {"time": _r4(t), "x": _r3(sx), "y": _r3(sy)}
                    if idx < len(pts) - 1:
                        nt, (nsx, nsy, _) = pts[idx + 1]
                        if ease == "stepped":
                            k["curve"] = "stepped"
                        else:
                            h = EASE_PRESETS.get(ease)
                            if h is not None and nt > t:
                                dt = nt - t
                                dx, dy = nsx - sx, nsy - sy
                                k["curve"] = [
                                    _r4(t + dt * h[0]), _r3(sx + dx * h[1]),
                                    _r4(t + dt * h[2]), _r3(sx + dx * h[3]),
                                    _r4(t + dt * h[0]), _r3(sy + dy * h[1]),
                                    _r4(t + dt * h[2]), _r3(sy + dy * h[3]),
                                ]
                    arr.append(k)
                bdict["scale"] = arr

            if bdict:
                bones_out[bone] = bdict

        slots_out: Dict[str, dict] = {}
        all_slots = set(self._attach.keys()) | set(self._rgba.keys())
        for slot in sorted(all_slots):
            sdict: dict = {}
            if slot in self._attach:
                pts = sorted(self._attach[slot].items())
                sdict["attachment"] = [{"time": _r4(t), "name": nm} for t, nm in pts]
            if slot in self._rgba:
                pts = sorted(self._rgba[slot].items())
                sdict["rgba"] = [{"time": _r4(t), "color": c} for t, c in pts]
            if sdict:
                slots_out[slot] = sdict

        anim: dict = {}
        if bones_out:
            anim["bones"] = bones_out
        if slots_out:
            anim["slots"] = slots_out

        # IK constraint timelines (MUST explicitly include bendPositive: false!)
        if self._ik:
            ik_out: Dict[str, List[dict]] = {}
            for cname, pts_map in sorted(self._ik.items()):
                ik_out[cname] = [
                    {"time": _r4(t), "mix": _r3(mv), "bendPositive": bp}
                    for t, (mv, bp) in sorted(pts_map.items())
                ]
            anim["ik"] = ik_out

        # Transform constraint timelines (MUST explicitly zero mixX/Y/Scale/Shear!)
        if self._tf_rot:
            tf_out: Dict[str, List[dict]] = {}
            for cname, pts_map in sorted(self._tf_rot.items()):
                tf_out[cname] = [
                    {
                        "time": _r4(t),
                        "mixRotate": _r3(mr),
                        "mixX": 0.0,
                        "mixY": 0.0,
                        "mixScaleX": 0.0,
                        "mixScaleY": 0.0,
                        "mixShearY": 0.0,
                    }
                    for t, mr in sorted(pts_map.items())
                ]
            anim["transform"] = tf_out

        if self._events:
            ev_list = []
            for t, nm, sval in sorted(self._events, key=lambda x: (x[0], x[1])):
                ed: dict = {"time": _r4(t), "name": nm}
                if sval != "":
                    ed["string"] = sval
                ev_list.append(ed)
            anim["events"] = ev_list
        return anim


# Common bone chain groups (covering ALL 14 movable groups!)
TAIL_CHAIN = ("tail_1", "tail_2", "tail_3", "tail_4", "tail_5")
HAIR_CENTRAL_CHAIN = ("hair_back_c1", "hair_back_c2", "hair_back_c3", "hair_back_c4")
HAIR_OUTER_CHAIN = ("hair_back_u1", "hair_back_u2")
HAIR_LOWER_CHAIN = ("hair_lower_l1", "hair_lower_l2")
COAT_L_CHAIN = ("coat_l_1", "coat_l_2", "coat_l_3")
COAT_R_CHAIN = ("coat_r_1", "coat_r_2", "coat_r_3")
RIBBON_L_CHAIN = ("ribbon_l_1", "ribbon_l_2", "ribbon_l_3")
RIBBON_R_CHAIN = ("ribbon_r_1", "ribbon_r_2", "ribbon_r_3")
SIDE_LOCK_N_CHAIN = ("hair_side_lock_near_1", "hair_side_lock_near_2")
SIDE_LOCK_F_CHAIN = ("hair_side_lock_far_1", "hair_side_lock_far_2")


def _add_wind_secondary(
    a: AnimBuilder,
    peaks: Sequence[Tuple[float, float]],
    scale_mag: float = 1.0,
    lag: float = 0.034,
    include_ahoge: bool = True,
) -> None:
    """Cohesive 2-5 frame lagged Anime Sakuga follow-through across ALL soft body/accessory groups."""
    clamped = [(t, max(-22.0, min(22.0, d * scale_mag))) for t, d in peaks]
    a.impulse_chain(HAIR_CENTRAL_CHAIN, clamped, lag_per_bone=lag, amp_mults=(0.48, 0.66, 0.82, 0.96))
    a.impulse_chain(HAIR_OUTER_CHAIN, clamped, lag_per_bone=lag * 1.1, amp_mults=(0.66, 0.92))
    a.impulse_chain(HAIR_LOWER_CHAIN, clamped, lag_per_bone=lag * 1.3, amp_mults=(0.76, 1.04))
    a.impulse_chain(TAIL_CHAIN, [(t, -d * 0.78) for t, d in clamped], lag_per_bone=lag, amp_mults=(0.58, 0.76, 0.92, 1.08, 1.24))
    a.impulse_chain(COAT_L_CHAIN, clamped, lag_per_bone=lag * 0.85, amp_mults=(0.62, 0.86, 1.10))
    a.impulse_chain(COAT_R_CHAIN, [(t, d * 0.78) for t, d in clamped], lag_per_bone=lag * 0.85, amp_mults=(0.58, 0.80, 1.02))
    a.impulse_chain(("coat_tail_r_lining",), [(t, d * 0.55) for t, d in clamped], lag_per_bone=lag * 0.8, amp_mults=(1.0,))
    a.impulse_chain(RIBBON_L_CHAIN, clamped, lag_per_bone=lag * 1.2, amp_mults=(0.82, 1.10, 1.38))
    a.impulse_chain(RIBBON_R_CHAIN, [(t, d * 0.88) for t, d in clamped], lag_per_bone=lag * 1.2, amp_mults=(0.78, 1.06, 1.32))
    a.impulse_chain(SIDE_LOCK_N_CHAIN, [(t, d * 0.55) for t, d in clamped], lag_per_bone=lag * 0.75, amp_mults=(0.24, 0.76))
    a.impulse_chain(SIDE_LOCK_F_CHAIN, [(t, d * 0.55) for t, d in clamped], lag_per_bone=lag * 0.75, amp_mults=(0.24, 0.76))
    a.impulse_chain(("earring_star_l",), [(t, d * 1.10) for t, d in clamped], lag_per_bone=0.02, amp_mults=(1.0,))
    a.impulse_chain(("hair_bun_r",), [(t, d * 0.25) for t, d in clamped], lag_per_bone=0.02, amp_mults=(1.0,))
    a.impulse_chain(("hairpin_star_l",), [(t, -d * 0.30) for t, d in clamped], lag_per_bone=0.02, amp_mults=(1.0,))
    a.impulse_chain(("hair_bangs_front",), [(t, d * 0.22) for t, d in clamped], lag_per_bone=0.02, amp_mults=(1.0,))
    a.impulse_chain(("skirt_ruffles",), [(t, d * 0.28) for t, d in clamped], lag_per_bone=0.025, amp_mults=(1.0,))
    a.impulse_chain(("skirt_apron",), [(t, d * 0.35) for t, d in clamped], lag_per_bone=0.025, amp_mults=(1.0,))
    a.impulse_chain(("shoe_r_bow",), [(t, -d * 0.55) for t, d in clamped], lag_per_bone=0.02, amp_mults=(1.0,))
    if include_ahoge:
        a.impulse_chain(("ahoge",), [(t, -d * 1.05) for t, d in clamped], lag_per_bone=0.025, amp_mults=(1.0,))
    a.impulse_chain(("potion_flask_hip",), [(t, d * 0.98) for t, d in clamped], lag_per_bone=0.03, amp_mults=(1.0,))


# =============================================================================
# 7 OFFICIAL SLAY THE SPIRE 2 SILENT ANIMATIONS (GATE #2C v3 — FULL 4-SEG LEGS!)
# =============================================================================

def _anim_idle_loop() -> dict:
    """1. idle_loop (2.80s): Alive elastic feline poise (KL 135..156 deg, IK <= 97.4%), subtle right-heel lift, silky hair/tail S-wave, safe ear twitches & live gaze."""
    D = 2.8
    a = AnimBuilder("idle_loop", D, loop=True)
    a.ground_shadow(True, 0.70)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.trans_seq("eye_r_iris", [(0.0, 0.0, 0.0), (0.65, 1.4, 0.3), (1.35, -1.7, -0.1), (2.10, 0.8, 0.3), (D, 0.0, 0.0)])
    a.trans_seq("eye_l_iris", [(0.0, 0.0, 0.0), (0.65, 1.1, 0.25), (1.35, -1.4, -0.1), (2.10, 0.65, 0.25), (D, 0.0, 0.0)])
    a.trans_seq("brow_r", [(0.0, 0.0, 0.0), (1.4, -0.35, 0.75), (D, 0.0, 0.0)])
    a.trans_seq("brow_l", [(0.0, 0.0, 0.0), (1.4, 0.25, 0.65), (D, 0.0, 0.0)])
    a.blink_micro(1.92, hold=0.085, mouth="mouth_01_smirk_fang", iris_r=(0.5, 0.25), iris_l=(0.4, 0.2))

    # Elastic feline knee bounce (KL 135..156 deg, IK <= 97.36%) + subtle right heel micro-lift!
    a.trans_seq("body_root", [(0.0, 0.0, -20.0), (1.4, 4.0, -4.0), (D, 0.0, -20.0)])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (1.4, 0.0, 0.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (1.4, 4.0, 4.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (1.4, -5.0), (D, 0.0)])
    a.rot_seq("shoe_r_bow", [(0.0, -1.5), (1.4, 5.5), (D, -1.5)])

    a.rot_seq("hip", [(0.0, -1.2), (1.4, 1.2), (D, -1.2)])
    a.rot_seq("spine_lower", [(0.0, -1.2), (1.4, 1.8), (D, -1.2)])
    a.rot_seq("chest", [(0.0, -1.4), (1.4, 2.2), (D, -1.4)])
    a.scale_seq("chest", [(0.0, 0.994, 0.988), (1.4, 1.018, 1.018), (D, 0.994, 0.988)])
    a.rot_seq("neck", [(0.0, 0.8), (1.4, -1.2), (D, 0.8)])
    a.rot_seq("head", [(0.0, 1.6), (1.4, -2.0), (D, 1.6)])

    # Independent staggered safe-envelope ear flicks + lively ahoge & ornaments
    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.47, 0.0), (0.55, -13.0, "snap"), (0.72, 2.5, "smooth"), (0.94, 0.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (1.57, 0.0), (1.65, 12.0, "snap"), (1.82, -2.4, "smooth"), (2.04, 0.0), (D, 0.0)])
    a.rot_seq("ahoge", [(0.0, -3.5), (0.7, 9.0), (1.4, -5.5), (2.1, 7.5), (D, -3.5)])
    a.rot_seq("hair_bun_r", [(0.0, -1.2), (1.4, 2.5), (D, -1.2)])
    a.rot_seq("hairpin_star_l", [(0.0, 1.2), (1.4, -2.8), (D, 1.2)])
    a.rot_seq("earring_star_l", [(0.0, -4.0), (0.75, 5.8), (1.55, -5.0), (2.25, 4.4), (D, -4.0)])
    a.rot_seq("hair_bangs_front", [(0.0, -1.0), (1.4, 1.6), (D, -1.0)])

    a.rot_seq("arm_r_upper", [(0.0, -3.0), (1.4, 3.8), (D, -3.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 3.2), (1.4, -4.2), (D, 3.2)])
    a.rot_seq("hand_r", [(0.0, -2.0), (1.45, 2.8), (D, -2.0)])
    a.rot_seq("dagger_r", [(0.0, -1.5), (1.5, 2.4), (D, -1.5)])

    a.rot_seq("arm_l_upper", [(0.0, 2.8), (1.4, -3.4), (D, 2.8)])
    a.rot_seq("arm_l_forearm", [(0.0, -3.0), (1.4, 4.0), (D, -3.0)])
    a.rot_seq("hand_l", [(0.0, 1.8), (1.5, -2.5), (D, 1.8)])
    a.rot_seq("dagger_l", [(0.0, 1.4), (1.55, -2.2), (D, 1.4)])

    a.rot_seq("skirt_ruffles", [(0.0, -1.4), (1.4, 1.8), (D, -1.4)])
    a.rot_seq("skirt_apron", [(0.0, -2.0), (1.4, 2.4), (D, -2.0)])
    a.rot_seq("potion_flask_hip", [(0.0, -3.4), (1.4, 4.2), (D, -3.4)])

    a.wave_chain_loop(TAIL_CHAIN, (5.4, 7.8, 10.2, 12.4, 14.5), cycles=1.0, phase0=0.0, phase_step=-0.62)
    a.wave_chain_loop(HAIR_CENTRAL_CHAIN, (2.6, 4.0, 5.4, 6.8), cycles=1.0, phase0=0.35, phase_step=-0.55)
    a.wave_chain_loop(HAIR_OUTER_CHAIN, (3.4, 5.4), cycles=1.0, phase0=0.65, phase_step=-0.65)
    a.wave_chain_loop(HAIR_LOWER_CHAIN, (4.2, 6.4), cycles=1.0, phase0=1.05, phase_step=-0.65)
    a.wave_chain_loop(COAT_L_CHAIN, (2.8, 4.4, 6.0), cycles=1.0, phase0=0.25, phase_step=-0.55)
    a.wave_chain_loop(COAT_R_CHAIN, (2.4, 3.8, 5.2), cycles=1.0, phase0=0.95, phase_step=-0.55)
    a.wave_chain_loop(RIBBON_L_CHAIN, (4.2, 6.6, 9.0), cycles=1.0, phase0=0.55, phase_step=-0.72)
    a.wave_chain_loop(RIBBON_R_CHAIN, (3.8, 6.0, 8.2), cycles=1.0, phase0=1.25, phase_step=-0.72)
    a.wave_chain_loop(SIDE_LOCK_N_CHAIN, (2.5, 4.0), cycles=1.0, phase0=0.4, phase_step=-0.55)
    a.wave_chain_loop(SIDE_LOCK_F_CHAIN, (2.5, 4.0), cycles=1.0, phase0=1.1, phase_step=-0.55)

    a.star_orbs_lissajous(amp_l=(15.0, 22.0), amp_r=(17.0, 24.0))
    return a.to_json()


def _anim_relaxed_loop() -> dict:
    """2. relaxed_loop (3.20s): Playful victory hip-pop & cute right-toe tap (-18 deg, KR=119 deg), lowered daggers, wide happy tail sweep & cheeky System 1 wink!"""
    D = 3.2
    a = AnimBuilder("relaxed_loop", D, loop=True)
    a.ground_shadow(True, 0.68)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang", sy_r=0.95, sy_l=0.95, iris_r=(0.6, 0.2), iris_l=(0.5, 0.2))
    a.face_micro(1.08, r_open=False, l_open=True, mouth="mouth_01_smirk_fang", sy_r=0.25, sy_l=1.04, iris_l=(1.0, 0.4), brow_r_rot=-6.0, brow_l_rot=4.0)
    a.face_micro(1.58, r_open=True, l_open=True, mouth="mouth_01_smirk_fang", sy_r=0.96, sy_l=0.96, iris_r=(0.3, 0.2), iris_l=(0.3, 0.2))
    a.blink_micro(2.60, hold=0.10, mouth="mouth_01_smirk_fang")

    # Playful hip pop shifting weight to left leg while right knee softens to 119 deg & right heel lifts into cute toe-tap!
    a.trans_seq("body_root", [(0.0, -8.0, -8.0), (1.6, 6.0, -18.0), (D, -8.0, -8.0)])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (D, 0.0, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (1.6, 24.0, 14.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (1.6, -18.0), (D, 0.0)])
    a.rot_seq("shoe_r_bow", [(0.0, 0.0), (1.6, 12.0), (D, 0.0)])

    a.rot_seq("hip", [(0.0, 2.0), (1.6, 3.5), (D, 2.0)])
    a.rot_seq("spine_lower", [(0.0, 2.6), (1.6, 4.2), (D, 2.6)])
    a.rot_seq("chest", [(0.0, 2.4), (1.6, 4.0), (D, 2.4)])
    a.scale_seq("chest", [(0.0, 0.996, 0.992), (1.6, 1.015, 1.015), (D, 0.996, 0.992)])
    a.rot_seq("neck", [(0.0, 1.5), (1.6, -2.0), (D, 1.5)])
    a.rot_seq("head", [(0.0, -4.0), (1.6, 3.5), (D, -4.0)])

    # Lowered playful daggers (safe arm envelopes!)
    a.rot_seq("arm_r_upper", [(0.0, 12.0), (1.6, 16.5), (D, 12.0)])
    a.rot_seq("arm_r_forearm", [(0.0, -14.0), (1.6, -18.0), (D, -14.0)])
    a.rot_seq("dagger_r", [(0.0, -10.0), (1.6, -6.0), (D, -10.0)])
    a.rot_seq("arm_l_upper", [(0.0, -10.0), (1.6, -14.0), (D, -10.0)])
    a.rot_seq("arm_l_forearm", [(0.0, -8.0), (1.6, -4.0), (D, -8.0)])
    a.rot_seq("dagger_l", [(0.0, -12.0), (1.6, -16.0), (D, -12.0)])

    a.rot_seq("ear_cat_r", [(0.0, -5.0), (1.18, -11.0), (2.2, 4.0), (D, -5.0)])
    a.rot_seq("ear_cat_l", [(0.0, 5.0), (1.18, 9.0), (2.2, -4.0), (D, 5.0)])
    a.rot_seq("ahoge", [(0.0, -5.0), (1.15, 13.0), (2.2, -7.0), (D, -5.0)])
    a.rot_seq("earring_star_l", [(0.0, -5.0), (1.6, 7.0), (D, -5.0)])
    a.rot_seq("hair_bun_r", [(0.0, -1.5), (1.6, 3.0), (D, -1.5)])
    a.rot_seq("hairpin_star_l", [(0.0, 1.5), (1.6, -3.0), (D, 1.5)])
    a.rot_seq("skirt_ruffles", [(0.0, -2.0), (1.6, 3.0), (D, -2.0)])
    a.rot_seq("skirt_apron", [(0.0, -2.5), (1.6, 3.5), (D, -2.5)])
    a.rot_seq("potion_flask_hip", [(0.0, -4.0), (1.6, 5.0), (D, -4.0)])

    a.wave_chain_loop(TAIL_CHAIN, (7.0, 10.0, 13.0, 15.8, 18.2), cycles=1.0, phase0=0.2, phase_step=-0.55)
    a.wave_chain_loop(HAIR_CENTRAL_CHAIN, (2.4, 3.6, 4.8, 6.0), cycles=1.0, phase0=0.5, phase_step=-0.52)
    a.wave_chain_loop(HAIR_OUTER_CHAIN, (3.2, 5.0), cycles=1.0, phase0=0.8, phase_step=-0.6)
    a.wave_chain_loop(HAIR_LOWER_CHAIN, (3.8, 5.8), cycles=1.0, phase0=1.0, phase_step=-0.6)
    a.wave_chain_loop(COAT_L_CHAIN, (2.6, 4.0, 5.4), cycles=1.0, phase0=0.3, phase_step=-0.5)
    a.wave_chain_loop(COAT_R_CHAIN, (2.2, 3.4, 4.8), cycles=1.0, phase0=0.9, phase_step=-0.5)
    a.wave_chain_loop(RIBBON_L_CHAIN, (3.5, 5.4, 7.2), cycles=1.0, phase0=0.6, phase_step=-0.68)
    a.wave_chain_loop(RIBBON_R_CHAIN, (3.2, 5.0, 6.8), cycles=1.0, phase0=1.2, phase_step=-0.68)
    a.wave_chain_loop(SIDE_LOCK_N_CHAIN, (2.2, 3.5), cycles=1.0, phase0=0.4, phase_step=-0.5)
    a.wave_chain_loop(SIDE_LOCK_F_CHAIN, (2.2, 3.5), cycles=1.0, phase0=1.0, phase_step=-0.5)
    a.star_orbs_lissajous(amp_l=(18.0, 18.0), amp_r=(20.0, 19.0))
    return a.to_json()


def _anim_low_health_loop() -> dict:
    """3. low_health_loop (1.50s): Balanced feline predator crouch (KL 100..108 / KR 109..118 deg), rear tiptoe braced, safe flattened ears (+24/-24), rapid pant & 2x agitated tail lash."""
    D = 1.5
    a = AnimBuilder("low_health_loop", D, loop=True)
    a.ground_shadow(True, 0.80)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.face_native(0.0, "expr_06_low_hp_defiant")

    a.trans_seq("body_root", [(0.0, 14.0, -76.0), (0.75, 18.0, -60.0), (D, 14.0, -76.0)])
    a.trans_seq("ik_foot_l", [(0.0, 34.0, 0.0), (D, 34.0, 0.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, -34.0, 8.0), (0.75, -32.0, 6.0), (D, -34.0, 8.0)])
    a.rot_seq("ik_foot_r", [(0.0, -14.0), (0.75, -10.0), (D, -14.0)])
    a.rot_seq("shoe_r_bow", [(0.0, 8.0), (0.75, 3.0), (D, 8.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.12, 1.05), (0.75, 1.07, 1.03), (D, 1.12, 1.05)])

    a.rot_seq("hip", [(0.0, -6.0), (0.75, -4.0), (D, -6.0)])
    a.rot_seq("spine_lower", [(0.0, -8.0), (0.75, -5.5), (D, -8.0)])
    a.rot_seq("chest", [(0.0, -8.0), (0.75, -5.5), (D, -8.0)])
    a.scale_seq("chest", [(0.0, 0.982, 0.968), (0.75, 1.040, 1.038), (D, 0.982, 0.968)])
    a.rot_seq("neck", [(0.0, 4.0), (0.75, 2.5), (D, 4.0)])
    a.rot_seq("head", [(0.0, 12.0), (0.75, 8.0), (D, 12.0)])

    # Safe-envelope trembling flattened airplane ears (+20..+24 / -24..-20) + crown-locked gravity hair drape!
    a.rot_seq("ear_cat_r", [(0.0, 24.0), (0.38, 21.0), (0.75, 20.0), (1.12, 23.5), (D, 24.0)])
    a.rot_seq("ear_cat_l", [(0.0, -24.0), (0.38, -21.0), (0.75, -20.0), (1.12, -23.5), (D, -24.0)])
    a.rot_seq("ahoge", [(0.0, -14.0), (0.75, -6.0), (D, -14.0)])
    a.rot_seq("hair_back_root", [(0.0, 16.0), (0.75, 11.0), (D, 16.0)])
    a.rot_seq("earring_star_l", [(0.0, 8.0), (0.75, -4.0), (D, 8.0)])
    a.rot_seq("hair_bun_r", [(0.0, 3.0), (0.75, 1.0), (D, 3.0)])
    a.rot_seq("hairpin_star_l", [(0.0, -3.0), (0.75, -1.0), (D, -3.0)])

    a.rot_seq("arm_r_upper", [(0.0, 22.0), (0.75, 26.0), (D, 22.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 18.0), (0.75, 12.0), (D, 18.0)])
    a.rot_seq("arm_l_upper", [(0.0, 24.0), (0.75, 18.0), (D, 24.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 22.0), (0.75, 26.0), (D, 22.0)])

    a.rot_seq("skirt_ruffles", [(0.0, 4.0), (0.75, 1.5), (D, 4.0)])
    a.rot_seq("skirt_apron", [(0.0, 5.0), (0.75, 2.0), (D, 5.0)])
    a.rot_seq("potion_flask_hip", [(0.0, 8.0), (0.75, -3.0), (D, 8.0)])

    a.wave_chain_loop(TAIL_CHAIN, (9.5, 13.0, 16.5, 19.5, 22.0), cycles=2.0, phase0=0.0, phase_step=-0.50, n_steps=12)
    a.wave_chain_loop(HAIR_CENTRAL_CHAIN, (3.8, 5.6, 7.2, 9.0), cycles=1.0, phase0=0.2, phase_step=-0.55)
    a.wave_chain_loop(HAIR_OUTER_CHAIN, (4.5, 6.8), cycles=1.0, phase0=0.4, phase_step=-0.6)
    a.wave_chain_loop(HAIR_LOWER_CHAIN, (5.2, 7.6), cycles=1.0, phase0=0.7, phase_step=-0.6)
    a.wave_chain_loop(COAT_L_CHAIN, (4.0, 6.0, 8.0), cycles=1.0, phase0=0.1, phase_step=-0.5)
    a.wave_chain_loop(COAT_R_CHAIN, (3.6, 5.4, 7.2), cycles=1.0, phase0=0.8, phase_step=-0.5)
    a.wave_chain_loop(RIBBON_L_CHAIN, (5.4, 7.8, 10.2), cycles=1.0, phase0=0.4, phase_step=-0.65)
    a.wave_chain_loop(RIBBON_R_CHAIN, (5.0, 7.4, 9.8), cycles=1.0, phase0=1.1, phase_step=-0.65)
    a.wave_chain_loop(SIDE_LOCK_N_CHAIN, (3.2, 5.2), cycles=1.0, phase0=0.2, phase_step=-0.5)
    a.wave_chain_loop(SIDE_LOCK_F_CHAIN, (3.2, 5.2), cycles=1.0, phase0=0.9, phase_step=-0.5)

    # Low flickering star orbs
    a.star_orbs_lissajous(amp_l=(8.0, 12.0), amp_r=(9.0, 13.0))
    a.rgba("star_orb_left", 0.0, 0.90, 0.92, 1.0, 0.72)
    a.rgba("star_orb_left", 0.75, 1.0, 1.0, 1.0, 1.0)
    a.rgba("star_orb_left", D, 0.90, 0.92, 1.0, 0.72)
    a.rgba("star_orb_right", 0.0, 1.0, 1.0, 1.0, 1.0)
    a.rgba("star_orb_right", 0.75, 0.90, 0.92, 1.0, 0.72)
    a.rgba("star_orb_right", D, 1.0, 1.0, 1.0, 1.0)
    return a.to_json()


def _anim_attack() -> dict:
    """4. attack (0.78s): Athletic leopard coil -> explosive +148..+164 martial-arts lunge (KL 102 deg, KR 130 deg straight drive, upright-spear -30 deg torso) -> dual +X rip!"""
    D = 0.78
    a = AnimBuilder("attack", D, loop=False)
    a.ground_shadow(True, 0.74)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.12, "expr_03_attack_fierce")
    a.face_micro(0.64, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.18, "vfx_ghost_snapshot", "cyan|0.72|0.34")
    a.event(0.24, "rim_cyan_slash")
    a.event(0.26, "vfx_gpu_burst", "burst_starlight_prismatic|560,445|1.1")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.15, -34.0, -60.0, "snap"),
        (0.26, 144.0, -48.0, "linear"),
        (0.30, 148.0, -50.0, "overshoot"),
        (0.38, 158.0, -54.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.15, -14.0, 0.0, "snap"),
        (0.21, 92.0, 22.0, "ease_out"),
        (0.26, 164.0, 0.0, "linear"),
        (0.30, 166.0, 0.0, "smooth"),
        (0.38, 172.0, 0.0, "smooth"),
        (0.56, 86.0, 14.0, "ease_out"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.21, -12.0), (0.26, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.15, -14.0, 0.0, "snap"),
        (0.26, 26.0, 16.0, "linear"),
        (0.30, 34.0, 14.0, "smooth"),
        (0.38, 56.0, 10.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.15, -8.0, "snap"), (0.26, -24.0, "linear"), (0.30, -22.0), (0.38, -18.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.15, -24.0, 0.0), (0.26, 128.0, 0.0), (0.38, 142.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0, "ease_in"), (0.15, 10.0, "snap"), (0.26, -9.0, "linear"), (0.30, -10.0, "overshoot"), (0.38, -11.0, "smooth"), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0, "ease_in"), (0.15, 10.0, "snap"), (0.26, -10.0, "linear"), (0.30, -11.0, "overshoot"), (0.38, -11.0, "smooth"), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0, "ease_in"), (0.15, 10.0, "snap"), (0.26, -11.0, "linear"), (0.30, -11.0, "overshoot"), (0.38, -12.0, "smooth"), (D, 0.0)])
    a.rot_seq("neck", [(0.0, 0.0), (0.15, -3.0), (0.26, 4.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0, "ease_in"), (0.15, -8.0, "snap"), (0.26, 14.0, "linear"), (0.30, 14.0), (0.38, 15.0, "smooth"), (D, 0.0)])

    # Pristine bare right shoulder (arm_r_upper <= +24 deg -> ZERO bulge/curled stub!) + heroic leading arm_l slash (+X laser tips!)
    a.rot_seq("arm_r_upper", [(0.0, 0.0, "ease_in"), (0.15, -18.0, "snap"), (0.26, 24.0, "linear"), (0.30, 22.0, "overshoot"), (0.38, 18.0, "smooth"), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0, "ease_in"), (0.15, -10.0, "snap"), (0.26, -8.0, "linear"), (0.30, -8.0, "overshoot"), (0.38, -6.0, "smooth"), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0, "ease_in"), (0.15, 4.0, "snap"), (0.26, 8.0, "linear"), (0.30, 6.0), (0.38, 6.0, "smooth"), (D, 0.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0, "ease_in"), (0.15, 168.0, "snap"), (0.26, 170.0, "linear"), (0.30, 162.0, "overshoot"), (0.38, 150.0, "smooth"), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0, "ease_in"), (0.15, -34.0, "snap"), (0.26, 82.0, "linear"), (0.30, 76.0, "overshoot"), (0.38, 66.0, "smooth"), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0, "ease_in"), (0.15, -20.0, "snap"), (0.26, 18.0, "linear"), (0.30, 14.0), (0.38, 10.0, "smooth"), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.15, 0.0), (0.26, -6.0, "linear"), (0.30, -8.0), (0.38, -10.0, "smooth"), (D, 0.0)])
    a.rot_seq("dagger_l", [(0.0, 0.0, "ease_in"), (0.15, -12.0, "snap"), (0.26, -94.0, "linear"), (0.30, -98.0, "overshoot"), (0.38, -104.0, "smooth"), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.15, -10.0), (0.26, 20.0), (0.44, 12.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.15, 10.0), (0.26, -20.0), (0.44, -12.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.15, -10.0), (0.26, 20.0), (0.38, 22.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.15, -32.0, 18.0), (0.26, 135.0, -30.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.15, -24.0, 24.0), (0.26, 170.0, -52.0, "overshoot"), (D, 0.0, 0.0)])
    a.rot_seq("star_orb_right", [(0.0, 0.0), (0.28, -58.0), (D, 0.0)])

    a.vfx_cue("vfx_back_speedlines", "vfx2_speedlines_burst", 0.16, 0.27, 0.48, (20.0, 60.0), (140.0, 40.0), scale_in=(0.75, 0.85), scale_peak=(1.55, 1.35), alpha_peak=0.78)
    a.vfx_cue("vfx_smear_blade", "vfx2_dagger_smear_arc", 0.22, 0.27, 0.36, (495.0, 55.0), (540.0, -15.0), rot_in=26.0, rot_out=-32.0, scale_in=(0.65, 0.72), scale_peak=(1.35, 1.25), alpha_peak=0.72)
    a.vfx_cue("vfx_slash_hero", "vfx2_crescent_prismatic_hero", 0.22, 0.29, 0.56, (505.0, 62.0), (575.0, -24.0), rot_in=42.0, rot_out=-44.0, scale_in=(0.65, 0.65), scale_peak=(1.48, 1.38), alpha_peak=0.88)
    a.vfx_cue("vfx_slash_cross", "vfx2_crescent_violet_cross", 0.24, 0.31, 0.58, (515.0, -25.0), (585.0, 65.0), rot_in=-36.0, rot_out=38.0, scale_in=(0.65, 0.65), scale_peak=(1.38, 1.30), alpha_peak=0.82)
    a.vfx_cue("vfx_impact_ring", "vfx2_shockwave_ring", 0.25, 0.32, 0.54, (555.0, 25.0), (595.0, 25.0), rot_in=0.0, rot_out=55.0, scale_in=(0.35, 0.35), scale_peak=(1.18, 1.18), alpha_peak=0.84)

    _add_wind_secondary(a, [(0.15, 14.0), (0.28, -22.0), (0.48, 11.0)], scale_mag=1.0, lag=0.035)
    return a.to_json()


def _anim_cast() -> dict:
    """5. cast (0.88s): Buoyant feline vault with BOTH shins folded back in mid-air (KL 77 / KR 85 deg, toes pointed -40/-48 deg) + true downward tilted flask (-92 deg) pouring normal-blend stream!"""
    D = 0.88
    a = AnimBuilder("cast", D, loop=False)
    a.ground_shadow(True, 0.70)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    # User A2: Keep natural coaxial default crystal-dagger grip in white bell lace cuff (ZERO sleeve/hand misalignment!)
    a.set_hand_l(0.12, "open_palm", False, hold_flask=True)
    a.set_hand_l(0.76, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.12, "expr_04_cast_smug")
    a.face_micro(0.76, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.30, "rim_emerald_cast")
    a.event(0.32, "vfx_gpu_burst", "stream_poison_droplets|458,575|0.88")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.15, -18.0, -68.0, "snap"),
        (0.36, 44.0, 92.0, "linear"),
        (0.41, 45.0, 90.0, "smooth"),  # 0.05s apex hitstop!
        (0.62, 22.0, -24.0, "ease_in"),
        (0.70, 14.0, -62.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0),
        (0.15, 0.0, 0.0, "snap"),
        (0.36, 26.0, 168.0, "linear"),
        (0.41, 26.0, 166.0, "smooth"),
        (0.62, 18.0, 6.0, "ease_in"),
        (0.70, 16.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.15, 0.0), (0.36, -34.0, "linear"), (0.41, -34.0), (0.62, -16.0), (0.70, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0),
        (0.15, -4.0, 0.0, "snap"),
        (0.36, -42.0, 232.0, "linear"),
        (0.41, -42.0, 228.0, "smooth"),
        (0.62, -6.0, 10.0, "ease_in"),
        (0.70, -4.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.15, -8.0), (0.36, -42.0, "linear"), (0.41, -42.0), (0.62, -20.0), (0.70, 0.0), (D, 0.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.36, 0.72, 0.72), (0.70, 1.08, 1.04), (D, 1.0, 1.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.36, 36.0, 0.0), (0.70, 12.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.15, 8.0, "snap"), (0.36, -6.0, "linear"), (0.41, -6.0), (0.70, -4.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.15, 8.0, "snap"), (0.36, -8.0, "linear"), (0.41, -8.0), (0.70, -5.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.15, 8.0, "snap"), (0.36, -8.0, "linear"), (0.41, -8.0), (0.70, -5.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.15, -6.0, "snap"), (0.36, 10.0, "linear"), (0.41, 10.0), (0.70, 4.0), (D, 0.0)])

    # User A2: Pristine smooth bare right shoulder (+12/-6/0) & coaxial default crystal dagger poised cleanly outward +X!
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.15, 6.0, "snap"), (0.36, 12.0, "linear"), (0.41, 12.0), (0.64, 6.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.15, -2.0, "snap"), (0.36, -6.0, "linear"), (0.41, -6.0), (0.64, -3.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.36, 0.0), (0.41, 0.0), (D, 0.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0), (0.15, 138.0, "snap"), (0.36, 158.0, "linear"), (0.41, 158.0), (0.64, 118.0), (D, 0.0)])

    # Far left open telekinetic palm levitating the nebula flask +80u FORWARD into open air (ZERO spill on white lace sleeve!)
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.15, 34.0, "snap"), (0.36, 86.0, "linear"), (0.41, 86.0), (0.62, 58.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.15, 10.0), (0.36, 20.0, "linear"), (0.41, 20.0), (0.62, 12.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.36, -10.0, "linear"), (0.41, -10.0), (0.64, -6.0), (D, 0.0)])
    a.trans_seq("potion_flask_hand", [(0.0, 0.0, 0.0), (0.18, 8.0, -34.0), (0.36, 18.0, -78.0, "linear"), (0.44, 18.0, -78.0), (0.66, 6.0, -24.0), (D, 0.0, 0.0)])
    a.rot_seq("potion_flask_hand", [(0.0, 0.0), (0.20, -45.0), (0.36, -206.0, "linear"), (0.44, -206.0), (0.66, -30.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.36, -14.0), (0.70, 6.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.36, 14.0), (0.70, -6.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.15, -10.0), (0.36, 22.0), (0.70, 8.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.36, 155.0, 72.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.36, 218.0, 68.0, "overshoot"), (D, 0.0, 0.0)])

    # Bold lush normal-blend poison stream pouring cleanly FORWARD-DOWNWARD from levitated forward spout (100% clear of white lace sleeve!) + crisp emerald magic halo (0 whiteout!)
    a.vfx_cue("vfx_back_vortex_a", "vfx2_poison_nebula_vortex", 0.24, 0.44, 0.80, (428.0, 165.0), (470.0, 180.0), rot_in=-30.0, rot_out=120.0, scale_peak=(1.22, 1.22), color=(0.45, 1.0, 0.78), alpha_peak=0.40)
    a.vfx_cue("vfx_poison_stream", "vfx2_poison_pour_stream", 0.28, 0.39, 0.58, (422.0, 260.0), (458.0, 212.0), rot_in=16.0, rot_out=24.0, scale_in=(0.68, 0.52), scale_peak=(1.28, 1.32), alpha_peak=0.98)
    a.vfx_cue("vfx_poison_vortex_front", "vfx2_poison_nebula_vortex", 0.30, 0.48, 0.82, (455.0, 140.0), (495.0, 162.0), rot_in=20.0, rot_out=-115.0, scale_peak=(0.98, 0.98), color=(0.38, 1.0, 0.72), alpha_peak=0.34)

    _add_wind_secondary(a, [(0.15, 10.0), (0.38, -20.0), (0.70, 12.0)], scale_mag=1.0, lag=0.036)
    return a.to_json()


def _anim_hurt() -> dict:
    """6. hurt (0.58s): 2-frame impact freeze -> realistic rear-braced knockback brake (rear right foot planted behind COM KR=134 deg, front left recoil lift KL=119 deg, balanced +21 deg torso recoil, safe airplane ears +24/-24)."""
    D = 0.58
    a = AnimBuilder("hurt", D, loop=False)
    a.ground_shadow(True, 0.72)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_native(0.0, "expr_05_hurt_wince")
    a.face_micro(0.48, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.02, "rim_impact_flash")
    a.event(0.03, "vfx_gpu_burst", "burst_shatter_shards|110,450|1.0")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "snap"),
        (0.05, -34.0, -22.0, "stepped"),
        (0.085, -34.0, -22.0, "overshoot"),
        (0.14, -84.0, -30.0, "smooth"),
        (0.32, -48.0, -42.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.05, -6.0, 10.0, "stepped"), (0.085, -6.0, 10.0), (0.14, -24.0, 34.0, "overshoot"), (0.32, -26.0, 0.0, "smooth"), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.05, 6.0, "stepped"), (0.085, 6.0), (0.14, 16.0, "overshoot"), (0.32, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.05, -42.0, 0.0, "stepped"), (0.085, -42.0, 0.0), (0.14, -126.0, 0.0, "overshoot"), (0.32, -68.0, 0.0, "smooth"), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.05, -2.0, "stepped"), (0.085, -2.0), (0.14, -4.0, "overshoot"), (0.32, 0.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.14, -92.0, 0.0), (0.32, -52.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.05, 4.0, "stepped"), (0.085, 4.0), (0.14, 6.0, "overshoot"), (0.32, 3.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.05, 5.0, "stepped"), (0.085, 5.0), (0.14, 7.0, "overshoot"), (0.32, 4.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.05, 6.0, "stepped"), (0.085, 6.0), (0.14, 8.0, "overshoot"), (0.32, 4.0), (D, 0.0)])
    a.rot_seq("neck", [(0.0, 0.0), (0.05, 3.0, "stepped"), (0.085, 3.0), (0.14, 4.0, "overshoot"), (0.32, 2.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.05, 5.0, "stepped"), (0.085, 5.0), (0.14, 6.0, "overshoot"), (0.32, 3.0), (D, 0.0)])

    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.14, 18.0, "overshoot"), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.14, 12.0, "overshoot"), (D, 0.0)])
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.14, -26.0, "overshoot"), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.14, -12.0, "overshoot"), (D, 0.0)])

    # Safe airplane ears (+24 / -24) with deep-socket rigid rotation -> ZERO ear gap!
    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.05, 24.0, "snap"), (0.18, 24.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.05, -24.0, "snap"), (0.18, -24.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.14, -10.0), (0.34, 6.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.14, -72.0, -38.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.14, -64.0, 26.0, "overshoot"), (D, 0.0, 0.0)])

    a.vfx_cue("vfx_impact_flash", "vfx2_impact_fracture_burst", 0.01, 0.07, 0.30, (145.0, 75.0), (135.0, 80.0), rot_in=-12.0, rot_out=28.0, scale_in=(0.35, 0.35), scale_peak=(1.32, 1.32))
    a.vfx_cue("vfx_impact_ring", "vfx2_shockwave_ring", 0.02, 0.10, 0.34, (150.0, 70.0), (140.0, 70.0), scale_in=(0.30, 0.30), scale_peak=(1.22, 1.22))

    _add_wind_secondary(a, [(0.14, -20.0), (0.36, 10.0)], scale_mag=0.95, lag=0.03)
    return a.to_json()


def _anim_die() -> dict:
    """7. die (1.25s): Dramatic stagger -> genuine grounded 1-knee assassin kneel (right knee resting ON floor y=24u + horizontal shin + flat front left foot KL=82/KR=83 deg, natural -30 deg forward torso lean, crown-locked gravity hair +42 deg)!"""
    D = 1.25
    a = AnimBuilder("die", D, loop=False)
    a.ground_shadow(True, 0.78)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_native(0.0, "expr_05_hurt_wince")
    a.face_native(0.46, "expr_06_low_hp_defiant")

    a.event(0.03, "rim_impact_flash")
    a.event(0.04, "vfx_gpu_burst", "burst_shatter_shards|105,460|1.1")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "snap"),
        (0.20, -48.0, -32.0, "overshoot"),
        (0.56, -20.0, -120.0, "ease_in"),
        (0.86, -16.0, -202.0, "overshoot"),
        (D, -16.0, -200.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.20, -16.0, 22.0), (0.56, 58.0, -14.0), (0.86, 112.0, -30.0), (D, 112.0, -30.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.20, 14.0), (0.56, 0.0), (0.86, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.20, -52.0, 0.0), (0.56, -82.0, 4.0), (0.86, -124.0, 12.0), (D, -124.0, 12.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.20, -6.0), (0.56, -24.0), (0.86, -46.0), (D, -46.0)])
    a.rot_seq("shoe_r_bow", [(0.0, 0.0), (0.86, 16.0), (D, 16.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.86, 1.32, 1.15), (D, 1.32, 1.15)])

    a.rot_seq("hip", [(0.0, 0.0), (0.20, 6.0), (0.56, -5.0), (0.86, -8.0), (D, -8.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.20, 7.0), (0.56, -7.0), (0.86, -10.0), (D, -10.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.20, 8.0), (0.56, -9.0), (0.86, -12.0), (D, -12.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.20, 10.0), (0.56, -8.0), (0.86, -12.0), (D, -12.0)])

    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.20, 14.0), (0.86, 24.0), (D, 24.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.86, -12.0), (D, -12.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0), (0.86, -24.0), (D, -24.0)])
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.20, -20.0), (0.86, -28.0), (D, -28.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.86, -18.0), (D, -18.0)])
    a.rot_seq("dagger_l", [(0.0, 0.0), (0.86, -22.0), (D, -22.0)])

    # Safe airplane ears (+24 / -24) + proportional crown-locked gravity hair drape (+42 deg cancels -42 deg head lean!)
    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.20, 24.0), (0.86, 24.0), (D, 24.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.20, -24.0), (0.86, -24.0), (D, -24.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.20, -10.0), (0.56, 28.0), (0.86, 40.0), (D, 42.0)])
    for i, b in enumerate(HAIR_CENTRAL_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.20, -6.0), (0.86, -3.0 - i * 1.1), (D, -2.5 - i * 1.0)])
    for i, b in enumerate(HAIR_OUTER_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.20, -8.0), (0.86, -3.5 - i * 1.8), (D, -3.0 - i * 1.4)])
    for i, b in enumerate(HAIR_LOWER_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.20, -8.0), (0.86, -2.8 - i * 1.4), (D, -2.2 - i * 1.1)])
    for i, b in enumerate(TAIL_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.20, 10.0), (0.86, -6.0 - i * 2.5), (D, -6.5 - i * 2.5)])
    for i, b in enumerate(COAT_L_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.86, -16.0 - i * 8.0), (D, -16.0 - i * 8.0)])
    for i, b in enumerate(COAT_R_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.86, 22.0 + i * 10.0), (D, 22.0 + i * 10.0)])
    for i, b in enumerate(RIBBON_L_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.86, -18.0 - i * 8.0), (D, -18.0 - i * 8.0)])
    for i, b in enumerate(RIBBON_R_CHAIN):
        a.rot_seq(b, [(0.0, 0.0), (0.86, 18.0 + i * 8.0), (D, 18.0 + i * 8.0)])
    a.rot_seq("skirt_ruffles", [(0.0, 0.0), (0.86, 6.0), (D, 6.0)])
    a.rot_seq("skirt_apron", [(0.0, 0.0), (0.86, 8.0), (D, 8.0)])
    a.rot_seq("potion_flask_hip", [(0.0, 0.0), (0.86, 12.0), (D, 12.0)])
    a.rot_seq("earring_star_l", [(0.0, 0.0), (0.86, 14.0), (D, 14.0)])
    a.rot_seq("ahoge", [(0.0, 0.0), (0.20, 18.0), (0.86, -12.0), (D, -12.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.24, -22.0, -35.0), (0.88, 20.0, -195.0), (D, 24.0, -210.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.24, -28.0, -45.0), (0.88, -26.0, -225.0), (D, -30.0, -240.0)])
    a.rgba("star_orb_left", 0.0, 1.0, 1.0, 1.0, 1.0)
    a.rgba("star_orb_left", 0.80, 0.82, 0.85, 0.96, 0.58)
    a.rgba("star_orb_left", D, 0.72, 0.76, 0.92, 0.40)
    a.rgba("star_orb_right", 0.0, 1.0, 1.0, 1.0, 1.0)
    a.rgba("star_orb_right", 0.80, 0.82, 0.85, 0.96, 0.58)
    a.rgba("star_orb_right", D, 0.72, 0.76, 0.92, 0.40)

    a.vfx_cue("vfx_impact_flash", "vfx2_impact_fracture_burst", 0.02, 0.10, 0.36, (165.0, 75.0), (155.0, 80.0), scale_in=(0.35, 0.35), scale_peak=(1.35, 1.35))
    return a.to_json()


# =============================================================================
# 10 PHASE 1 EXCLUSIVE CARD ACTION SHOWSTOPPERS (100% GATE-A STS2 FAITHFUL!)
# =============================================================================

def _anim_card_strike() -> dict:
    """#01 Strike (0.76s · Attack 6 dmg): Athletic coil -> explosive +164..+180 martial-arts lunge (KL 100 deg, KR 126 deg straight rear drive, -31 deg spear torso) -> dual +X cleave!"""
    D = 0.76
    a = AnimBuilder("card_strike", D, loop=False)
    a.ground_shadow(True, 0.74)
    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.10, "expr_03_attack_fierce")
    a.face_micro(0.62, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.17, "vfx_ghost_snapshot", "cyan|0.76|0.34")
    a.event(0.23, "rim_cyan_slash")
    a.event(0.25, "vfx_gpu_burst", "burst_starlight_prismatic|595,450|1.25")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.14, -38.0, -68.0, "snap"),
        (0.25, 156.0, -60.0, "linear"),
        (0.29, 162.0, -62.0, "overshoot"),
        (0.38, 172.0, -66.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.14, -18.0, 0.0, "snap"),
        (0.20, 96.0, 22.0, "ease_out"),
        (0.25, 174.0, 0.0, "linear"),
        (0.29, 176.0, 0.0, "smooth"),
        (0.38, 182.0, 0.0, "smooth"),
        (0.56, 90.0, 16.0, "ease_out"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.20, -12.0), (0.25, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.14, -16.0, 0.0, "snap"),
        (0.25, 38.0, 18.0, "linear"),
        (0.29, 48.0, 16.0, "smooth"),
        (0.38, 72.0, 10.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.14, -10.0, "snap"), (0.25, -26.0, "linear"), (0.29, -24.0), (0.38, -18.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.14, -28.0, 0.0), (0.25, 144.0, 0.0), (0.38, 158.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0, "ease_in"), (0.14, 12.0, "snap"), (0.25, -9.0, "linear"), (0.29, -10.0, "overshoot"), (0.38, -11.0, "smooth"), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0, "ease_in"), (0.14, 12.0, "snap"), (0.25, -11.0, "linear"), (0.29, -11.0, "overshoot"), (0.38, -11.0, "smooth"), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0, "ease_in"), (0.14, 12.0, "snap"), (0.25, -11.0, "linear"), (0.29, -11.0, "overshoot"), (0.38, -12.0, "smooth"), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0, "ease_in"), (0.14, -10.0, "snap"), (0.25, 16.0, "linear"), (0.29, 16.0), (0.38, 16.0, "smooth"), (D, 0.0)])

    # Pristine bare right shoulder (+26/-8/+8/dagger +168 -> laser +X!) + heroic leading arm_l slash!
    a.rot_seq("arm_r_upper", [(0.0, 0.0, "ease_in"), (0.14, -20.0, "snap"), (0.25, 26.0, "linear"), (0.29, 24.0, "overshoot"), (0.38, 18.0, "smooth"), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0, "ease_in"), (0.14, -10.0, "snap"), (0.25, -8.0, "linear"), (0.29, -8.0, "overshoot"), (0.38, -6.0, "smooth"), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0, "ease_in"), (0.14, 4.0, "snap"), (0.25, 8.0, "linear"), (0.29, 6.0), (0.38, 6.0, "smooth"), (D, 0.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0, "ease_in"), (0.14, 168.0, "snap"), (0.25, 168.0, "linear"), (0.29, 160.0, "overshoot"), (0.38, 146.0, "smooth"), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0, "ease_in"), (0.14, -36.0, "snap"), (0.25, 84.0, "linear"), (0.29, 78.0, "overshoot"), (0.38, 68.0, "smooth"), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0, "ease_in"), (0.14, -22.0, "snap"), (0.25, 18.0, "linear"), (0.29, 14.0), (0.38, 10.0, "smooth"), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.14, 0.0), (0.25, -6.0, "linear"), (0.29, -8.0), (0.38, -10.0, "smooth"), (D, 0.0)])
    a.rot_seq("dagger_l", [(0.0, 0.0, "ease_in"), (0.14, -14.0, "snap"), (0.25, -86.0, "linear"), (0.29, -92.0, "overshoot"), (0.38, -100.0, "smooth"), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.14, -12.0), (0.25, 22.0), (0.44, 14.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.14, 12.0), (0.25, -22.0), (0.44, -14.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.14, -12.0), (0.25, 22.0), (0.38, 24.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.14, -36.0, 18.0), (0.25, 140.0, 15.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.14, -22.0, 22.0), (0.25, 195.0, -58.0, "overshoot"), (D, 0.0, 0.0)])

    a.vfx_cue("vfx_back_speedlines", "vfx2_speedlines_burst", 0.15, 0.26, 0.46, (10.0, 65.0), (160.0, 45.0), scale_in=(0.75, 0.85), scale_peak=(1.65, 1.40), alpha_peak=0.78)
    a.vfx_cue("vfx_smear_blade", "vfx2_dagger_smear_arc", 0.21, 0.26, 0.36, (525.0, 62.0), (575.0, -18.0), rot_in=32.0, rot_out=-36.0, scale_in=(0.68, 0.72), scale_peak=(1.45, 1.30), alpha_peak=0.72)
    a.vfx_cue("vfx_slash_hero", "vfx2_crescent_prismatic_hero", 0.22, 0.28, 0.56, (535.0, 68.0), (610.0, -28.0), rot_in=48.0, rot_out=-44.0, scale_in=(0.70, 0.70), scale_peak=(1.68, 1.55), alpha_peak=0.88)
    a.vfx_cue("vfx_impact_ring", "vfx2_shockwave_ring", 0.24, 0.31, 0.52, (585.0, 30.0), (625.0, 30.0), rot_in=0.0, rot_out=60.0, scale_in=(0.35, 0.35), scale_peak=(1.28, 1.28), alpha_peak=0.84)
    a.vfx_cue("vfx_star_burst", "vfx_star_burst_4pt", 0.25, 0.32, 0.50, (595.0, 42.0), (635.0, 52.0), rot_in=-10.0, rot_out=75.0, scale_in=(0.32, 0.32), scale_peak=(1.15, 1.15), alpha_peak=0.82)

    _add_wind_secondary(a, [(0.14, 15.0), (0.27, -24.0), (0.46, 12.0)], scale_mag=1.05, lag=0.034)
    return a.to_json()


def _anim_card_defend() -> dict:
    """#02 Defend (0.88s · Skill 5 Block): Asymmetric cat-brace crouch (KL 83 / KR 76 deg, rear braced tiptoe -28 deg), both open palms pressing towering 4-layer crystal prism shield!"""
    D = 0.88
    a = AnimBuilder("card_defend", D, loop=False)
    a.ground_shadow(True, 0.76)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.06, "open_palm", False)
    a.set_hand_l(0.06, "open_palm", False, False)
    a.set_hand_r(0.76, "default", True)
    a.set_hand_l(0.76, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.08, "expr_06_low_hp_defiant")
    a.face_micro(0.74, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.14, "rim_gold_ward")
    a.event(0.28, "rim_gold_ward")
    a.event(0.28, "vfx_gpu_burst", "burst_shield_sparks|250,390|1.3")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "snap"),
        (0.14, -32.0, -68.0, "overshoot"),
        (0.26, -34.0, -68.0, "snap"),
        (0.28, -40.0, -76.0, "linear"),
        (0.33, -40.0, -76.0, "smooth"),  # 0.05s claw-impact hitstop!
        (0.62, -28.0, -64.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.14, 16.0, 0.0), (0.28, 16.0, 0.0, "linear"), (0.33, 16.0, 0.0), (0.62, 16.0, 0.0), (D, 0.0, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.14, -68.0, 6.0), (0.28, -78.0, 8.0, "linear"), (0.33, -78.0, 8.0), (0.62, -62.0, 6.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.14, -16.0), (0.28, -18.0, "linear"), (0.33, -18.0), (0.62, -14.0), (D, 0.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.28, 1.16, 1.06), (D, 1.0, 1.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.14, 3.0), (0.28, 4.0, "linear"), (0.33, 4.0), (0.62, 3.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.14, 4.0), (0.28, 5.0, "linear"), (0.33, 5.0), (0.62, 4.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.14, 4.0), (0.28, 5.0, "linear"), (0.33, 5.0), (0.62, 4.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.14, -5.0), (0.28, -6.0, "linear"), (0.33, -6.0), (0.62, -4.0), (D, 0.0)])

    # Pristine bare right shoulder (+26/+8/+6) + far left palm solidly bracing crystal shield!
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.14, 26.0, "overshoot"), (0.28, 22.0), (0.62, 24.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.14, 8.0, "overshoot"), (0.28, 6.0), (0.62, 8.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.14, 6.0), (0.62, 6.0), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.14, 36.0, "overshoot"), (0.28, 32.0), (0.62, 36.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.14, 14.0), (0.28, 12.0), (0.62, 14.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.14, -8.0), (0.62, -8.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.14, 22.0, "snap"), (0.28, 24.0, "snap"), (0.62, 18.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.14, -22.0, "snap"), (0.28, -24.0, "snap"), (0.62, -18.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.14, -10.0), (0.28, -14.0), (0.62, -8.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.14, 210.0, 120.0, "overshoot"), (0.62, 205.0, 118.0), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.14, -85.0, -340.0, "overshoot"), (0.62, -80.0, -335.0), (D, 0.0, 0.0)])

    # GB-3b: Push shield ring & barrier cleanly +42u/+22u forward so left white arc NEVER crosses bodice/waist!
    a.vfx_cue("vfx_shield_wall", "vfx2_shield_hex_barrier", 0.10, 0.28, 0.78, (218.0, 10.0), (236.0, 10.0), rot_in=20.0, rot_out=-30.0, scale_in=(0.45, 0.55), scale_peak=(1.42, 1.50), alpha_peak=0.78)
    a.vfx_cue("vfx_shield_ring", "vfx2_shield_halo_ring_outer", 0.11, 0.30, 0.80, (234.0, 12.0), (250.0, 12.0), rot_in=-25.0, rot_out=60.0, scale_in=(0.40, 0.40), scale_peak=(1.34, 1.34), alpha_peak=0.68)
    a.vfx_cue("vfx_shield_prism", "vfx2_shield_prism_4pt", 0.12, 0.28, 0.78, (214.0, 12.0), (228.0, 12.0), rot_in=-6.0, rot_out=4.0, scale_in=(0.38, 0.38), scale_peak=(1.48, 1.52), alpha_peak=0.94)
    a.vfx_cue("vfx_shield_sparks", "vfx2_enemy_claw_sparks", 0.27, 0.33, 0.56, (278.0, 24.0), (298.0, 18.0), rot_in=8.0, rot_out=-10.0, scale_in=(0.55, 0.55), scale_peak=(1.35, 1.35))

    _add_wind_secondary(a, [(0.14, 14.0), (0.30, -20.0), (0.64, 8.0)], scale_mag=0.95, lag=0.032)
    return a.to_json()


def _anim_card_neutralize() -> dict:
    """#03 Neutralize (0.72s · 0-cost Attack 3 dmg + 1 Weak): Low leopard lunge (KL 77 deg, rear tiptoe skim -36 deg), laser-horizontal left thrust (-0.1 deg) piercing 8-spiked ring & ruby shatter core!"""
    D = 0.72
    a = AnimBuilder("card_neutralize", D, loop=False)
    a.ground_shadow(True, 0.74)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.08, "open_palm", False)
    a.set_hand_l(0.08, "default", True, False)
    a.set_hand_r(0.62, "default", True)
    a.set_hand_l(0.62, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.10, "expr_03_attack_fierce")
    a.face_micro(0.60, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.15, "vfx_ghost_snapshot", "cyan|0.72|0.32")
    a.event(0.22, "rim_cyan_slash")
    a.event(0.24, "vfx_gpu_burst", "burst_shatter_shards|615,468|1.3")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.12, -26.0, -64.0, "snap"),
        (0.23, 148.0, -62.0, "linear"),
        (0.28, 152.0, -62.0, "smooth"),
        (0.44, 114.0, -54.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.12, -10.0, 0.0, "snap"),
        (0.18, 92.0, 20.0, "ease_out"),
        (0.23, 166.0, 0.0, "linear"),
        (0.28, 168.0, 0.0, "smooth"),
        (0.44, 122.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0, "ease_in"),
        (0.12, -16.0, 0.0, "snap"),
        (0.23, 32.0, 16.0, "linear"),
        (0.28, 40.0, 14.0, "smooth"),
        (0.44, 46.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.12, -8.0), (0.23, -28.0, "linear"), (0.28, -26.0), (0.44, -10.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.12, -20.0, 0.0), (0.23, 140.0, 0.0), (0.44, 104.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.12, 8.0, "snap"), (0.23, -9.0, "linear"), (0.28, -9.0), (0.44, -5.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.12, 10.0, "snap"), (0.23, -10.0, "linear"), (0.28, -10.0), (0.44, -6.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.12, 10.0, "snap"), (0.23, -11.0, "linear"), (0.28, -11.0), (0.44, -6.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.12, -6.0, "snap"), (0.23, 14.0, "linear"), (0.28, 14.0), (0.44, 6.0), (D, 0.0)])

    # Recalibrated for -30 deg spear torso -> exact same laser horizontal -0.1 deg left thrust!
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.12, -24.0, "snap"), (0.23, 86.0, "linear"), (0.28, 86.0), (0.44, 68.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.12, -20.0, "snap"), (0.23, 28.0, "linear"), (0.28, 28.0), (0.44, 18.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.12, 0.0), (0.23, -10.0, "linear"), (0.28, -10.0), (0.44, -6.0), (D, 0.0)])
    a.rot_seq("dagger_l", [(0.0, 0.0), (0.12, -16.0, "snap"), (0.23, -110.0, "linear"), (0.28, -110.0), (0.44, -84.0), (D, 0.0)])

    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.12, -18.0), (0.23, -24.0), (0.44, -14.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.12, -12.0), (0.23, -16.0), (0.44, -10.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.23, 18.0), (0.44, 10.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.23, -18.0), (0.44, -10.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.12, -10.0), (0.23, 28.0), (0.44, 16.0), (D, 0.0)])

    a.vfx_cue("vfx_back_speedlines", "vfx2_speedlines_burst", 0.13, 0.23, 0.42, (20.0, 45.0), (170.0, 45.0), scale_peak=(1.55, 1.25), alpha_peak=0.75)
    a.vfx_cue("vfx_impact_ring", "vfx2_neutralize_spike_ring", 0.21, 0.27, 0.54, (535.0, 50.0), (565.0, 50.0), rot_in=-14.0, rot_out=36.0, scale_in=(0.28, 0.28), scale_peak=(1.42, 1.42), alpha_peak=0.92)
    a.vfx_cue("vfx_impact_shatter", "vfx2_aura_core_shatter", 0.23, 0.30, 0.58, (605.0, 50.0), (665.0, 52.0), rot_in=0.0, rot_out=28.0, scale_in=(0.40, 0.40), scale_peak=(1.38, 1.38))

    _add_wind_secondary(a, [(0.12, 12.0), (0.24, -22.0), (0.46, 10.0)], scale_mag=1.0, lag=0.032)
    return a.to_json()


def _anim_card_survivor() -> dict:
    """#04 Survivor (0.94s · Skill 8 Block + Discard EXACTLY 1 Card): Comedic tiptoe-slip panic pushing +X shield with left palm while grabbing twice after THE ONE escaping card (>=201u clear of head!)."""
    D = 0.94
    a = AnimBuilder("card_survivor", D, loop=False)
    a.ground_shadow(True, 0.72)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.06, "open_palm", False)
    a.set_hand_l(0.06, "open_palm", False, False)
    a.set_hand_r(0.82, "default", True)
    a.set_hand_l(0.82, "default", True, False)

    a.face_native(0.04, "expr_05_hurt_wince")
    a.face_micro(0.80, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.16, "rim_gold_ward")
    a.event(0.22, "vfx_gpu_burst", "burst_shield_sparks|265,420|1.0")
    a.event(0.26, "vfx_gpu_burst", "burst_card_stardust|-320,680|1.25")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "snap"),
        (0.14, -44.0, -40.0, "snap"),
        (0.30, -62.0, -44.0, "overshoot"),
        (0.50, -38.0, -34.0, "overshoot"),
        (0.72, -18.0, -42.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.14, -18.0, 14.0), (0.30, -16.0, 32.0, "overshoot"), (0.50, -22.0, 10.0, "overshoot"), (0.72, -12.0, 0.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.14, 12.0), (0.30, 20.0, "overshoot"), (0.50, -16.0, "overshoot"), (0.72, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.14, -58.0, 4.0), (0.30, -94.0, 6.0, "overshoot"), (0.50, -56.0, 8.0, "overshoot"), (0.72, -26.0, 0.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.14, -14.0), (0.30, -18.0, "overshoot"), (0.50, -16.0, "overshoot"), (0.72, 0.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.30, -64.0, 0.0), (0.50, -38.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.14, 4.0), (0.30, 5.0, "overshoot"), (0.50, 4.0), (0.72, 2.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.14, 5.0), (0.30, 6.0, "overshoot"), (0.50, 4.0), (0.72, 2.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.14, 5.0), (0.30, 6.0, "overshoot"), (0.50, 4.0), (0.72, 2.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.14, 8.0), (0.30, -8.0), (0.50, 6.0), (0.72, -4.0), (D, 0.0)])

    # Cuff-aligned panic reach: left palm pushes +X shield (hand_l -8 deg), right palm grabs after card (hand_r +8 deg -> ZERO sleeve clip!)
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.14, 34.0, "snap"), (0.30, 32.0), (0.50, 36.0), (0.72, 20.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.14, 14.0), (0.30, 14.0), (0.50, 14.0), (0.72, 8.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.14, -8.0), (0.30, -8.0), (0.64, -6.0), (D, 0.0)])

    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.14, -20.0, "snap"), (0.30, -26.0, "overshoot"), (0.50, -26.0, "overshoot"), (0.72, -12.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.14, -14.0, "snap"), (0.30, -18.0, "overshoot"), (0.50, -10.0, "overshoot"), (0.72, -6.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.30, 8.0), (0.50, 8.0), (D, 0.0)])

    # Safe-envelope flat airplane ears (+24 / -24) + frantic bouncing ahoge!
    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.14, 24.0, "snap"), (0.30, 24.0), (0.50, 22.0), (0.72, 16.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.14, -24.0, "snap"), (0.30, -24.0), (0.50, -22.0), (0.72, -16.0), (D, 0.0)])
    a.rot_seq("ahoge", [(0.0, 0.0), (0.14, 26.0, "snap"), (0.30, -22.0, "snap"), (0.50, 22.0, "snap"), (0.72, -8.0), (D, 0.0)])

    a.vfx_cue("vfx_shield_wall", "vfx2_shield_hex_barrier", 0.10, 0.28, 0.78, (210.0, 20.0), (228.0, 22.0), rot_in=-8.0, rot_out=8.0, scale_peak=(1.40, 1.48), alpha_peak=0.90)
    a.vfx_cue("vfx_shield_sparks", "vfx2_enemy_claw_sparks", 0.22, 0.29, 0.50, (265.0, 36.0), (288.0, 28.0), scale_peak=(1.22, 1.22))
    # STRICTLY 1 SINGLE DISSOLVING CARD (STS2: Discard 1 card!), >= 201u clear of head on EVERY frame!
    a.vfx_cue("vfx_card_01", "vfx2_star_card_dissolve", 0.16, 0.44, 0.82, (-285.0, 195.0), (-395.0, 385.0), rot_in=-14.0, rot_out=118.0, scale_in=(0.48, 0.48), scale_peak=(1.25, 1.25), alpha_peak=0.98)

    _add_wind_secondary(a, [(0.14, 20.0), (0.32, -18.0), (0.54, 15.0)], scale_mag=1.0, lag=0.035, include_ahoge=False)
    return a.to_json()


def _anim_card_shiv() -> dict:
    """#05 Shiv (0.66s · 0-cost Attack 4 dmg, Exhaust — SINGLE BLADE!): Full-extension forward left-arm whip throw (open palm reaching right to Shiv tail — ZERO empty gap!) + pristine rear bare shoulder + normal-blend golden moon!"""
    D = 0.66
    a = AnimBuilder("card_shiv", D, loop=False)
    a.ground_shadow(True, 0.72)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.10, "default", True)
    a.set_hand_l(0.10, "open_palm", False, False)
    a.set_hand_r(0.56, "default", True)
    a.set_hand_l(0.56, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_micro(0.10, r_open=True, l_open=True, mouth="mouth_02_grin_fierce", sy_r=0.90, sy_l=0.90, iris_r=(2.4, 0.2), iris_l=(1.9, 0.2), brow_r_rot=6.0, brow_l_rot=-5.0)
    a.face_micro(0.54, r_open=True, l_open=True, mouth="mouth_01_smirk_fang", sy_r=1.0, sy_l=1.0)

    a.event(0.18, "rim_cyan_slash")
    a.event(0.20, "vfx_gpu_burst", "burst_starlight_prismatic|445,495|1.2")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.12, -26.0, -64.0, "snap"),
        (0.22, 86.0, -62.0, "linear"),
        (0.255, 86.0, -62.0, "smooth"),  # 0.035s supersonic release hitstop!
        (0.42, 68.0, -56.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.12, -10.0, 0.0, "snap"), (0.22, 98.0, 0.0, "linear"), (0.255, 98.0, 0.0), (0.42, 76.0, 0.0), (D, 0.0, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.12, -14.0, 0.0, "snap"), (0.22, -6.0, 16.0, "linear"), (0.255, -6.0, 16.0), (0.42, 0.0, 8.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.12, -8.0), (0.22, -26.0, "linear"), (0.255, -26.0), (0.42, -16.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.22, 68.0, 0.0), (0.42, 54.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.12, 10.0, "snap"), (0.22, -8.0, "linear"), (0.255, -8.0), (0.42, -5.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.12, 11.0, "snap"), (0.22, -9.0, "linear"), (0.255, -9.0), (0.42, -6.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.12, 11.0, "snap"), (0.22, -9.0, "linear"), (0.255, -9.0), (0.42, -6.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.12, -8.0, "snap"), (0.22, 11.0, "linear"), (0.255, 11.0), (0.42, 6.0), (D, 0.0)])

    # Far left arm whips ALL THE WAY FORWARD +X to throw the crystal Shiv (open palm fingertips kiss Shiv pommel -> ZERO empty gap!)
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.12, -34.0, "snap"), (0.22, 62.0, "linear"), (0.255, 62.0), (0.42, 52.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.12, -18.0, "snap"), (0.22, 16.0, "linear"), (0.255, 16.0), (0.42, 12.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.12, -4.0), (0.22, -8.0, "linear"), (0.255, -8.0), (0.42, -6.0), (D, 0.0)])

    # Near right arm sweeps gracefully back-low for counterbalance (pristine tucked bare shoulder -6 deg, dagger_r laser +X!)
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.12, 12.0, "snap"), (0.22, -6.0, "linear"), (0.255, -6.0), (0.42, -4.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.12, -6.0), (0.22, -10.0, "linear"), (0.255, -10.0), (0.42, -8.0), (D, 0.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0), (0.22, 188.0, "linear"), (0.255, 188.0), (0.42, 152.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.22, 16.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.22, -16.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.12, -10.0), (0.22, 18.0), (D, 0.0)])

    # Normal-blend golden moon in upper-right sky + SINGLE supersonic stiletto launching DEAD-CENTER off outstretched left fingertips!
    a.vfx_cue("vfx_back_speedlines", "vfx2_speedlines_burst", 0.16, 0.24, 0.46, (80.0, 85.0), (260.0, 85.0), scale_peak=(1.60, 1.15), alpha_peak=0.72)
    a.vfx_cue("vfx_moon_easter", "vfx2_crescent_moon_easter", 0.14, 0.24, 0.46, (345.0, 298.0), (370.0, 322.0), rot_in=-18.0, rot_out=24.0, scale_in=(0.45, 0.45), scale_peak=(1.12, 1.12), alpha_peak=1.0, pop_sec=0.04)
    a.vfx_cue("vfx_blade_01", "vfx2_crystal_shiv_hero", 0.19, 0.26, 0.56, (445.0, 62.0), (795.0, 62.0), rot_in=0.0, rot_out=0.0, scale_in=(0.68, 0.68), scale_peak=(1.28, 1.28), scale_out=(1.32, 1.24), pop_sec=0.025, pos_mid=(492.0, 62.0))
    a.vfx_cue("vfx_streak_01", "vfx2_shiv_speed_streak", 0.19, 0.28, 0.54, (415.0, 62.0), (715.0, 62.0), rot_in=0.0, rot_out=0.0, scale_in=(0.65, 0.68), scale_peak=(1.55, 1.25), alpha_peak=0.78, pop_sec=0.025)
    a.vfx_cue("vfx_impact_ring", "vfx2_sonic_star_ring", 0.20, 0.27, 0.44, (455.0, 62.0), (465.0, 62.0), rot_in=-12.0, rot_out=24.0, scale_in=(0.30, 0.42), scale_peak=(0.85, 1.15), alpha_peak=0.84)
    a.vfx_cue("vfx_slash_hero", "vfx2_sonic_star_ring", 0.24, 0.32, 0.49, (565.0, 62.0), (580.0, 62.0), rot_in=15.0, rot_out=-22.0, scale_in=(0.35, 0.48), scale_peak=(0.95, 1.32), alpha_peak=0.80)
    a.vfx_cue("vfx_slash_cross", "vfx2_sonic_star_ring", 0.28, 0.37, 0.54, (675.0, 62.0), (695.0, 62.0), rot_in=-20.0, rot_out=30.0, scale_in=(0.40, 0.55), scale_peak=(1.05, 1.48), alpha_peak=0.76)

    _add_wind_secondary(a, [(0.12, 12.0), (0.23, -20.0), (0.44, 8.0)], scale_mag=1.0, lag=0.03)
    return a.to_json()


def _anim_card_blade_dance() -> dict:
    """#06 Blade Dance (1.16s · Skill Add 4 Shivs to Hand): Effortless moonlit levitation (+58u airy hover, gracefully hanging pointed-toe legs), sly bewitching fang smirk (mouth_01_smirk_fang), BOTH arms naturally draped & softly opened at her sides telekinetically summoning ALL 4 FOREGROUND razor stilettos ABOVE tail & hair!"""
    D = 1.16
    a = AnimBuilder("card_blade_dance", D, loop=False)
    a.ground_shadow(True, 0.68)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.14, "open_palm", False)
    a.set_hand_l(0.14, "open_palm", False, False)
    a.set_hand_r(0.98, "default", True)
    a.set_hand_l(0.98, "default", True, False)

    # User A1: Pure locked native full-face expr_01_default_predator (bright confident heterochromia eyes + fang smirk — ZERO System-1 distortion!)
    a.face_native(0.0, "expr_01_default_predator")

    a.event(0.32, "vfx_ghost_snapshot", "cyan|0.76|0.48")
    a.event(0.45, "rim_prismatic_overdrive")
    a.event(0.48, "vfx_gpu_burst", "burst_starlight_prismatic|280,520|0.82")
    a.event(0.56, "vfx_ghost_snapshot", "magenta|0.76|0.48")

    # Effortless weightless moonlit levitation (+58u hover, gracefully draped legs KL=139 / KR=111 deg, dainty pointed toes!)
    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.16, -8.0, -48.0, "snap"),
        (0.46, 10.0, 58.0, "linear"),
        (0.56, 10.0, 60.0, "smooth"),  # 0.10s ethereal levitation float!
        (0.78, 8.0, 34.0, "smooth"),
        (0.94, 4.0, -32.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0),
        (0.16, -4.0, 0.0),
        (0.46, -18.0, 62.0, "linear"),
        (0.56, -18.0, 64.0),
        (0.78, -10.0, 34.0),
        (0.94, 0.0, 0.0),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.16, 0.0), (0.46, -30.0, "linear"), (0.56, -30.0), (0.78, -18.0), (0.94, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0),
        (0.16, 6.0, 4.0),
        (0.46, 16.0, 108.0, "linear"),
        (0.56, 16.0, 110.0),
        (0.78, 10.0, 62.0),
        (0.94, 0.0, 0.0),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.16, -8.0), (0.46, -38.0, "linear"), (0.56, -38.0), (0.78, -22.0), (0.94, 0.0), (D, 0.0)])
    a.rot_seq("shoe_r_bow", [(0.0, 0.0), (0.46, 16.0), (D, 0.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.46, 0.78, 0.78), (0.94, 1.04, 1.02), (D, 1.0, 1.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.46, 10.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.16, -4.0, "snap"), (0.46, 3.0, "linear"), (0.56, 3.0), (0.78, 2.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.16, -5.0, "snap"), (0.46, 4.0, "linear"), (0.56, 4.0), (0.78, 2.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.16, -5.0, "snap"), (0.46, 5.0, "linear"), (0.56, 5.0), (0.78, 3.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.16, 4.0, "snap"), (0.46, -6.0, "linear"), (0.56, -6.0), (0.78, -3.0), (D, 0.0)])

    # BOTH arms naturally draped & softly opened at her sides (telekinetic summon! ZERO chest-slapping, ZERO raised hand, ZERO collarbone seam, ZERO folded tris!)
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.16, 4.0, "snap"), (0.46, 2.0, "linear"), (0.56, 2.0), (0.78, 1.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.16, -8.0), (0.46, -18.0, "linear"), (0.56, -18.0), (0.78, -11.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.46, -11.0), (0.56, -11.0), (0.78, -7.0), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.16, -8.0, "snap"), (0.46, 14.0, "linear"), (0.56, 14.0), (0.78, 10.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.46, 6.0, "linear"), (0.56, 6.0), (0.78, 4.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.46, -10.0), (0.78, -8.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.46, -10.0), (0.86, 4.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.46, 10.0), (0.86, -4.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.16, -10.0), (0.46, 16.0), (0.86, 8.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.16, -24.0, -14.0), (0.46, -105.0, 120.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.16, 24.0, -14.0), (0.46, 110.0, 15.0, "overshoot"), (D, 0.0, 0.0)])

    # GB-3a: Jewel-clear moonlit octagram & orbital ribbon (ZERO pure-white headlight glare; foreground ring removed!)
    a.vfx_cue("vfx_back_vortex_a", "vfx2_blade_summon_rune", 0.16, 0.48, 1.04, (14.0, 118.0), (22.0, 126.0), rot_in=-45.0, rot_out=155.0, scale_in=(0.65, 0.65), scale_peak=(2.18, 2.18), alpha_peak=0.44)
    a.vfx_cue("vfx_back_vortex_b", "vfx2_backflip_rainbow_arc", 0.20, 0.52, 1.00, (18.0, 122.0), (24.0, 130.0), rot_in=-70.0, rot_out=210.0, scale_in=(0.72, 0.64), scale_peak=(2.25, 1.78), alpha_peak=0.36)

    # ALL 4 razor stilettos strictly in FOREGROUND (vfx_blade_01..04 ABOVE tail & hair!) in wide telekinetic quad constellation!
    a.vfx_blade_orbit_hover("vfx_blade_03", 0.20, 0.48, 1.04, (-160.0, 345.0), (-315.0, 230.0), (-290.0, 215.0), 135.0, 166.0, 168.0, scale_peak=1.10)
    a.vfx_blade_orbit_hover("vfx_blade_04", 0.24, 0.52, 1.04, (-300.0, 125.0), (-320.0,  15.0), (-292.0,   6.0), 178.0, -158.0, -154.0, scale_peak=1.10)
    a.vfx_blade_orbit_hover("vfx_blade_01", 0.20, 0.48, 1.06, ( 260.0, 365.0), ( 352.0, 232.0), ( 326.0, 218.0),  46.0,  16.0,  14.0, scale_peak=1.12)
    a.vfx_blade_orbit_hover("vfx_blade_02", 0.24, 0.52, 1.06, ( 315.0, 125.0), ( 345.0,   8.0), ( 318.0,   0.0),  -6.0, -24.0, -22.0, scale_peak=1.12)
    a.vfx_cue("vfx_star_burst", "vfx_star_burst_4pt", 0.34, 0.50, 0.94, (352.0, 235.0), (352.0, 235.0), rot_in=-15.0, rot_out=85.0, scale_in=(0.38, 0.38), scale_peak=(0.82, 0.82), alpha_peak=0.52)

    _add_wind_secondary(a, [(0.16, 18.0), (0.46, -22.0), (0.78, 14.0), (0.94, -10.0)], scale_mag=1.12, lag=0.036)
    return a.to_json()


def _anim_card_deadly_poison() -> dict:
    """#07 Deadly Poison (0.94s · Skill 5 Poison): Playful asymmetric lunge (KL 90 / rear tiptoe -28 deg), left flask truly tilted downward (-104 deg, >=150u drop) pouring normal-blend emerald stream onto horizontal +3.7 deg right blade!"""
    D = 0.94
    a = AnimBuilder("card_deadly_poison", D, loop=False)
    a.ground_shadow(True, 0.72)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.10, "default", True)
    a.set_hand_l(0.10, "open_palm", False, hold_flask=True)
    a.set_hand_r(0.82, "default", True)
    a.set_hand_l(0.82, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_native(0.10, "expr_04_cast_smug")
    a.face_micro(0.80, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.28, "rim_emerald_cast")
    a.event(0.30, "vfx_gpu_burst", "stream_poison_droplets|352,515|0.85")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.16, -24.0, -64.0, "snap"),
        (0.42, 48.0, -76.0, "linear"),
        (0.54, 48.0, -76.0, "snap"),  # 0.12s mischievous pour hold (sleek KL ~100 deg athletic stance!)
        (0.64, 72.0, -70.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.16, -6.0, 0.0), (0.42, 58.0, 0.0, "linear"), (0.54, 58.0, 0.0), (0.64, 74.0, 0.0), (D, 0.0, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.16, -14.0, 0.0), (0.42, -12.0, 18.0, "linear"), (0.54, -12.0, 18.0), (0.64, 8.0, 12.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.16, -8.0), (0.42, -28.0, "linear"), (0.54, -28.0), (0.64, -20.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.42, 38.0, 0.0), (0.64, 58.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.16, 5.0), (0.42, -6.0, "linear"), (0.54, -6.0), (0.64, -8.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.16, 6.0), (0.42, -7.0, "linear"), (0.54, -7.0), (0.64, -9.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.16, 6.0), (0.42, -8.0, "linear"), (0.54, -8.0), (0.64, -9.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.16, -4.0), (0.42, 15.0, "linear"), (0.54, 15.0), (0.64, 14.0), (D, 0.0)])

    # Pristine bare right shoulder (+28/+14/-4/dagger +142 -> laser horizontal -1.3 deg +X blade reaching x=272!), telekinetic forward-floating flask pouring right onto blade tip!
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.16, 16.0, "snap"), (0.42, 28.0, "linear"), (0.54, 28.0), (0.64, 24.0, "snap"), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.16, 6.0, "snap"), (0.42, 14.0, "linear"), (0.54, 14.0), (0.64, 8.0, "snap"), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.42, -4.0, "linear"), (0.54, -4.0), (0.64, -2.0), (D, 0.0)])
    a.rot_seq("dagger_r", [(0.0, 0.0), (0.16, 142.0, "snap"), (0.42, 142.0, "linear"), (0.54, 142.0), (0.64, 140.0, "snap"), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.16, 62.0, "snap"), (0.42, 95.0, "linear"), (0.54, 95.0), (0.64, 78.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.16, 14.0), (0.42, 26.0, "linear"), (0.54, 26.0), (0.64, 18.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.16, -4.0), (0.42, -10.0, "linear"), (0.54, -10.0), (0.64, -8.0), (D, 0.0)])
    # Telekinetic forward-offset nebula flask floating cleanly in open air (+97u clear of palm & white lace cuff, >=160u drop above horizontal blade!)
    a.trans_seq("potion_flask_hand", [(0.0, 0.0, 0.0), (0.20, 22.0, -22.0), (0.42, 52.0, -40.0, "linear"), (0.54, 52.0, -40.0), (0.64, 24.0, -20.0), (D, 0.0, 0.0)])
    a.rot_seq("potion_flask_hand", [(0.0, 0.0), (0.20, -45.0), (0.42, -224.0, "linear"), (0.54, -224.0), (0.64, -100.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.42, -14.0), (0.64, 10.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.42, 14.0), (0.64, -10.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.42, 18.0), (0.64, 24.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.42, 135.0, 34.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.42, 195.0, 58.0, "overshoot"), (D, 0.0, 0.0)])

    # Bold lush normal-blend emerald stream pouring FORWARD-DOWN from exact corked bottle lip onto gleaming horizontal crystal blade tip (ZERO sleeve spill!)
    a.vfx_cue("vfx_back_vortex_a", "vfx2_poison_nebula_vortex", 0.22, 0.46, 0.86, (210.0, -72.0), (260.0, -37.0), rot_in=-25.0, rot_out=135.0, scale_peak=(1.40, 1.24), color=(0.50, 1.0, 0.78), alpha_peak=0.48)
    a.vfx_cue("vfx_poison_stream", "vfx2_poison_pour_stream", 0.28, 0.42, 0.58, (326.0, 174.0), (344.0, 152.0), rot_in=14.0, rot_out=22.0, scale_in=(0.74, 0.56), scale_peak=(1.22, 1.20), alpha_peak=0.98)
    a.vfx_cue("vfx_poison_blade", "vfx2_poison_blade_coat", 0.30, 0.48, 0.78, (188.0, 92.0), (255.0, 56.0), rot_in=-1.0, rot_out=-22.0, scale_in=(0.45, 0.50), scale_peak=(1.12, 1.04), color=(0.52, 1.0, 0.74), alpha_peak=0.68)
    a.vfx_cue("vfx_poison_vortex_front", "vfx2_poison_nebula_vortex", 0.34, 0.54, 0.88, (315.0, -15.0), (390.0, 20.0), rot_in=30.0, rot_out=-125.0, scale_peak=(0.96, 0.92), color=(0.42, 1.0, 0.72), alpha_peak=0.34)

    _add_wind_secondary(a, [(0.16, 10.0), (0.42, -16.0), (0.66, -14.0)], scale_mag=0.95, lag=0.035)
    return a.to_json()


def _anim_card_acrobatics() -> dict:
    """#08 Acrobatics (0.92s · Skill Draw 3, Discard 1): High aerial vault with BOTH shins deeply folded back (KL 69 / KR 83 deg, pointed toes -46/-54 deg), sweeping EXACTLY 3 cards inward & flicking 1 dissolving card outward!"""
    D = 0.92
    a = AnimBuilder("card_acrobatics", D, loop=False)
    a.ground_shadow(True, 0.70)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.12, "open_palm", False)
    a.set_hand_l(0.12, "open_palm", False, False)
    a.set_hand_r(0.80, "default", True)
    a.set_hand_l(0.80, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_micro(0.16, r_open=False, l_open=True, mouth="mouth_02_grin_fierce", sy_r=0.25, sy_l=1.05, iris_l=(1.4, 0.5), brow_r_rot=-8.0, brow_l_rot=6.0)
    a.face_micro(0.76, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.28, "rim_gold_ward")
    a.event(0.34, "vfx_ghost_snapshot", "cyan|0.56|0.34|-78")
    a.event(0.42, "vfx_gpu_burst", "burst_card_stardust|-250,655|1.15")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.14, -18.0, -94.0, "snap"),
        (0.40, 22.0, 168.0, "linear"),
        (0.45, 22.0, 166.0, "smooth"),  # 0.05s aerial hang hitstop!
        (0.66, 12.0, -20.0, "ease_in"),
        (0.74, 8.0, -86.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [(0.0, 0.0, 0.0), (0.14, 0.0, 0.0, "snap"), (0.40, -34.0, 302.0, "linear"), (0.45, -34.0, 298.0), (0.66, 10.0, 8.0, "ease_in"), (0.74, 8.0, 0.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.14, 0.0), (0.40, -46.0, "linear"), (0.45, -46.0), (0.66, -20.0), (0.74, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [(0.0, 0.0, 0.0), (0.14, -4.0, 0.0, "snap"), (0.40, -78.0, 365.0, "linear"), (0.45, -78.0, 360.0), (0.66, -6.0, 10.0, "ease_in"), (0.74, -4.0, 0.0), (D, 0.0, 0.0)])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.14, -8.0), (0.40, -54.0, "linear"), (0.45, -54.0), (0.66, -24.0), (0.74, 0.0), (D, 0.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.40, 0.58, 0.58), (0.74, 1.12, 1.05), (D, 1.0, 1.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.14, 8.0), (0.40, 16.0, "linear"), (0.45, 16.0), (0.74, -6.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.14, 8.0), (0.40, 14.0, "linear"), (0.45, 14.0), (0.74, -6.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.14, 8.0), (0.40, 14.0, "linear"), (0.45, 14.0), (0.74, -6.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.40, -16.0, "linear"), (0.45, -16.0), (0.74, 6.0), (D, 0.0)])

    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.40, -24.0, "overshoot"), (0.74, -10.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.40, -16.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.40, -6.0), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.40, 92.0, "overshoot"), (0.74, 16.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.40, 26.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.40, -8.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.40, -16.0), (0.74, 10.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.40, 16.0), (0.74, -10.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.40, 155.0, 140.0, "overshoot"), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.40, -115.0, 120.0, "overshoot"), (D, 0.0, 0.0)])

    a.vfx_cue("vfx_back_vortex_a", "vfx2_card_vortex_ribbon", 0.16, 0.44, 0.84, (10.0, 90.0), (30.0, 110.0), rot_in=-65.0, rot_out=195.0, scale_peak=(1.65, 1.55), alpha_peak=0.72)
    a.vfx_cue("vfx_back_vortex_b", "vfx2_card_vortex_ribbon", 0.20, 0.48, 0.86, (20.0, 60.0), (35.0, 80.0), rot_in=115.0, rot_out=-145.0, scale_peak=(1.45, 1.38), alpha_peak=0.62)

    # GB-2: EXACTLY Draw 3 in wide-open unoccluded right-side fan (ALL >=135u from face, 0 hair burial!) + Discard 1 cleanly flicked to open left!
    a.vfx_card_orbit("vfx_card_back_01", "vfx2_star_card_blue_gold", 0.22, 0.68, ( 415.0, 435.0), ( 325.0, 365.0), ( 235.0, 295.0),  42.0,   20.0, (1.02, 1.02))
    a.vfx_card_orbit("vfx_card_01",      "vfx2_star_card_blue_gold", 0.18, 0.64, ( 445.0, 290.0), ( 355.0, 235.0), ( 265.0, 185.0),  18.0,    2.0, (1.02, 1.02))
    a.vfx_card_orbit("vfx_card_02",      "vfx2_star_card_blue_gold", 0.22, 0.68, ( 390.0, 125.0), ( 305.0,  92.0), ( 225.0,  72.0), -28.0,  -16.0, (1.02, 1.02))
    a.vfx_card_orbit("vfx_card_04",      "vfx2_star_card_dissolve",  0.30, 0.86, (-185.0, 195.0), (-290.0, 265.0), (-385.0, 330.0), -14.0, -175.0, (1.08, 1.08))

    _add_wind_secondary(a, [(0.14, 14.0), (0.42, -24.0), (0.74, 18.0)], scale_mag=1.05, lag=0.036)
    return a.to_json()


def _anim_card_backflip() -> dict:
    """#09 Backflip (0.96s · Skill 5 Block + Draw 2): Deep squat (KL 77 deg) -> TRUE +360 deg CCW tight-ball FK tuck somersault (+68/-115/-36) -> toes-first cushioned land + crystal shield + EXACTLY 2 draw cards!"""
    D = 0.96
    a = AnimBuilder("card_backflip", D, loop=False)
    a.ground_shadow(True, 0.72)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_r(0.14, "open_palm", False)
    a.set_hand_l(0.14, "open_palm", False, False)
    a.set_hand_r(0.84, "default", True)
    a.set_hand_l(0.84, "default", True, False)

    a.face_micro(0.0, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")
    a.face_micro(0.16, r_open=True, l_open=True, mouth="mouth_02_grin_fierce", sy_r=0.92, sy_l=0.92, iris_r=(1.8, -0.4), iris_l=(1.5, -0.3))
    a.face_micro(0.82, r_open=True, l_open=True, mouth="mouth_01_smirk_fang")

    a.event(0.29, "vfx_ghost_snapshot", "cyan|0.76|0.44")
    a.event(0.32, "rim_gold_ward")
    a.event(0.45, "vfx_ghost_snapshot", "magenta|0.76|0.42")
    a.event(0.46, "vfx_gpu_burst", "burst_starlight_prismatic|-65,580|1.25")
    a.event(0.65, "rim_gold_ward")

    # Smooth IK & Foot-Level mix 1.0 -> 0.0 (airborne pure FK tight-ball somersault!) -> 1.0 (toes-first cushion!)
    for ik_name in ("ik_leg_l", "ik_leg_r"):
        a.ik_mix(ik_name, 0.0, 1.0, bend_positive=False)
        a.ik_mix(ik_name, 0.13, 1.0, bend_positive=False)
        a.ik_mix(ik_name, 0.16, 0.0, bend_positive=False)
        a.ik_mix(ik_name, 0.60, 0.0, bend_positive=False)
        a.ik_mix(ik_name, 0.64, 1.0, bend_positive=False)
        a.ik_mix(ik_name, D, 1.0, bend_positive=False)

    for tf_name in ("tf_foot_l_level", "tf_foot_r_level"):
        a.tf_rot_mix(tf_name, 0.0, 1.0)
        a.tf_rot_mix(tf_name, 0.13, 1.0)
        a.tf_rot_mix(tf_name, 0.16, 0.0)
        a.tf_rot_mix(tf_name, 0.60, 0.0)
        a.tf_rot_mix(tf_name, 0.64, 1.0)
        a.tf_rot_mix(tf_name, D, 1.0)

    # Gate A TRUE tight cat-ball FK tuck during airborne somersault (+68/-115/-36 & +62/-110/-40)!
    a.rot_seq("leg_l_thigh", [(0.0, 0.0), (0.14, 0.0), (0.26, 62.0), (0.38, 68.0), (0.51, 56.0), (0.63, 0.0), (D, 0.0)])
    a.rot_seq("leg_l_shin",  [(0.0, 0.0), (0.14, 0.0), (0.26, -104.0), (0.38, -115.0), (0.51, -92.0), (0.63, 0.0), (D, 0.0)])
    a.rot_seq("leg_l_foot",  [(0.0, 0.0), (0.14, 0.0), (0.38, -36.0), (0.63, 0.0), (D, 0.0)])
    a.rot_seq("leg_r_thigh", [(0.0, 0.0), (0.14, 0.0), (0.26, 56.0), (0.38, 62.0), (0.51, 52.0), (0.63, 0.0), (D, 0.0)])
    a.rot_seq("leg_r_shin",  [(0.0, 0.0), (0.14, 0.0), (0.26, -98.0), (0.38, -110.0), (0.51, -88.0), (0.63, 0.0), (D, 0.0)])
    a.rot_seq("leg_r_foot",  [(0.0, 0.0), (0.14, 0.0), (0.38, -40.0), (0.63, 0.0), (D, 0.0)])

    # TRUE +360 deg CCW aerial somersault!
    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "ease_in"),
        (0.14, 16.0, -116.0, "snap"),
        (0.26, -36.0, 122.0, "linear"),
        (0.38, -88.0, 190.0, "linear"),
        (0.51, -122.0, 115.0, "linear"),
        (0.63, -100.0, -34.0, "ease_in"),
        (0.69, -96.0, -112.0, "overshoot"),
        (D, 0.0, -18.0),
    ])
    a.rot_seq("body_root", [
        (0.0, 0.0, "linear"),
        (0.14, 0.0, "ease_out"),
        (0.26, 90.0, "linear"),
        (0.38, 180.0, "linear"),
        (0.51, 270.0, "linear"),
        (0.63, 360.0, "linear"),
        (0.69, 360.0, "linear"),
        (D, 360.0),
    ])

    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0),
        (0.14, 12.0, 0.0),
        (0.63, -84.0, 12.0, "ease_in"),
        (0.69, -84.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.14, 0.0), (0.63, -24.0), (0.69, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0),
        (0.14, -2.0, 0.0),
        (0.63, -104.0, 16.0, "ease_in"),
        (0.69, -106.0, 12.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.14, -10.0), (0.63, -26.0), (0.69, -18.0), (D, 0.0)])
    a.scale_seq("vfx_ground_shadow", [(0.0, 1.0, 1.0), (0.38, 0.54, 0.54), (0.69, 1.15, 1.06), (D, 1.0, 1.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.38, -74.0, 0.0), (0.69, -92.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.14, -12.0), (0.26, 10.0), (0.38, 14.0), (0.51, 8.0), (0.69, -10.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.14, -12.0), (0.26, 10.0), (0.38, 12.0), (0.51, 8.0), (0.69, -10.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.14, -12.0), (0.26, 10.0), (0.38, 12.0), (0.51, 8.0), (0.69, -10.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.14, 10.0), (0.38, -12.0), (0.69, 14.0), (D, 0.0)])

    # Pristine bare right shoulder during aerial tuck & landing (-26..+24 deg)!
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.26, -22.0), (0.38, -26.0), (0.51, -18.0), (0.69, 24.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.26, -12.0), (0.38, -16.0), (0.51, -10.0), (0.69, 10.0), (D, 0.0)])
    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.26, 64.0), (0.38, 76.0), (0.51, 64.0), (0.69, 72.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.26, 18.0), (0.38, 22.0), (0.51, 18.0), (0.69, 22.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.38, 20.0), (0.69, -14.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.38, -20.0), (0.69, 14.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.38, -125.0, 165.0), (0.69, 110.0, -30.0), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.38, -155.0, 130.0), (0.69, -45.0, -85.0), (D, 0.0, 0.0)])

    a.vfx_cue("vfx_back_vortex_a", "vfx2_backflip_rainbow_arc", 0.16, 0.44, 0.84, (-48.0, 120.0), (-64.0, 130.0), rot_in=-35.0, rot_out=285.0, scale_in=(0.60, 0.60), scale_peak=(1.58, 1.58), alpha_peak=0.92)
    a.vfx_cue("vfx_shield_prism", "vfx2_backflip_star_shuriken", 0.58, 0.70, 0.88, (230.0, 35.0), (265.0, 42.0), rot_in=-45.0, rot_out=35.0, scale_in=(0.45, 0.45), scale_peak=(1.34, 1.34), alpha_peak=0.96)
    a.vfx_cue("vfx_shield_wall", "vfx2_shield_hex_barrier", 0.58, 0.70, 0.88, (240.0, 28.0), (275.0, 34.0), scale_in=(0.45, 0.45), scale_peak=(1.18, 1.24), alpha_peak=0.72)

    # EXACTLY 2 gleaming draw cards (STS2: Gain 5 Block + Draw 2 cards!)
    a.vfx_cue("vfx_card_01", "vfx2_star_card_blue_gold", 0.44, 0.66, 0.84, (295.0, 345.0), (255.0, 240.0), rot_in=42.0, rot_out=-12.0, scale_in=(0.45, 0.45), scale_peak=(1.02, 1.02), alpha_peak=0.98)
    a.vfx_cue("vfx_card_02", "vfx2_star_card_blue_gold", 0.48, 0.70, 0.86, (340.0, 255.0), (295.0, 160.0), rot_in=-35.0, rot_out=14.0, scale_in=(0.45, 0.45), scale_peak=(1.02, 1.02), alpha_peak=0.98)

    _add_wind_secondary(a, [(0.14, -14.0), (0.38, 22.0), (0.69, -20.0)], scale_mag=1.0, lag=0.032)
    return a.to_json()


def _anim_card_after_image() -> dict:
    """#10 After Image (1.02s · Power Card Domain Activation!): Regal dancer slide & tiptoe swivel (-64 -> +76, KL 98 / KR 109 deg) opening sanctuary rune + double-helix barrier + 4 persistent holographic clones + cool turn-back glance!"""
    D = 1.02
    a = AnimBuilder("card_after_image", D, loop=False)
    a.ground_shadow(True, 0.68)

    a.set_hand_r(0.0, "default", True)
    a.set_hand_l(0.0, "default", True, False)
    a.set_hand_l(0.08, "open_palm", False, False)
    a.set_hand_l(0.88, "default", True, False)

    # Pure locked native expr_01_default_predator (regal confident gaze, 0 squint distortion!)
    a.face_native(0.0, "expr_01_default_predator")

    # GB-1: 4 wide stepped holographic clones fanning left (-190 / -136 / -84 / -44) into unmistakable rainbow echelon!
    a.event(0.16, "vfx_ghost_snapshot", "cyan|0.76|0.95|-190")
    a.event(0.24, "rim_prismatic_overdrive")
    a.event(0.25, "vfx_ghost_snapshot", "violet|0.78|0.90|-136")
    a.event(0.34, "vfx_ghost_snapshot", "magenta|0.80|0.85|-84")
    a.event(0.41, "vfx_ghost_snapshot", "gold|0.82|0.80|-44")
    a.event(0.48, "vfx_gpu_burst", "burst_starlight_prismatic|340,490|0.62")
    a.event(0.52, "rim_prismatic_overdrive")

    a.trans_seq("body_root", [
        (0.0, 0.0, -18.0, "smooth"),
        (0.16, -64.0, -68.0, "snap"),
        (0.28, -4.0, 24.0, "smooth"),
        (0.44, 76.0, -78.0, "linear"),
        (0.58, 76.0, -78.0, "smooth"),  # 0.14s Power-domain activation hold!
        (0.72, 56.0, -54.0, "smooth"),
        (D, 0.0, -18.0),
    ])
    a.trans_seq("ik_foot_l", [
        (0.0, 0.0, 0.0, "smooth"),
        (0.16, -56.0, 0.0, "snap"),
        (0.28, 8.0, 42.0, "smooth"),
        (0.44, 88.0, 0.0, "linear"),
        (0.58, 88.0, 0.0, "smooth"),
        (0.72, 62.0, 0.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_l", [(0.0, 0.0), (0.28, -26.0), (0.44, 0.0), (D, 0.0)])
    a.trans_seq("ik_foot_r", [
        (0.0, 0.0, 0.0, "smooth"),
        (0.16, -118.0, 18.0, "snap"),
        (0.28, -52.0, 58.0, "smooth"),
        (0.44, 4.0, 22.0, "linear"),
        (0.58, 4.0, 22.0, "smooth"),
        (0.72, 8.0, 10.0, "smooth"),
        (D, 0.0, 0.0),
    ])
    a.rot_seq("ik_foot_r", [(0.0, 0.0), (0.16, -24.0), (0.28, -32.0), (0.44, -28.0, "linear"), (0.58, -28.0), (0.72, -16.0), (D, 0.0)])
    a.trans_seq("vfx_ground_shadow", [(0.0, 0.0, 0.0), (0.16, -62.0, 0.0), (0.44, 68.0, 0.0), (0.72, 48.0, 0.0), (D, 0.0, 0.0)])

    a.rot_seq("hip", [(0.0, 0.0), (0.16, 10.0), (0.28, -4.0), (0.44, -8.0, "linear"), (0.58, -8.0), (0.72, 4.0), (D, 0.0)])
    a.rot_seq("spine_lower", [(0.0, 0.0), (0.16, 10.0), (0.28, -5.0), (0.44, -8.0, "linear"), (0.58, -8.0), (0.72, 5.0), (D, 0.0)])
    a.rot_seq("chest", [(0.0, 0.0), (0.16, 10.0), (0.28, -5.0), (0.44, -8.0, "linear"), (0.58, -8.0), (0.72, 5.0), (D, 0.0)])
    a.rot_seq("head", [(0.0, 0.0), (0.16, -10.0), (0.28, 6.0), (0.44, -12.0, "linear"), (0.58, -12.0), (0.72, -12.0), (D, 0.0)])

    # Pristine bare right shoulder domain activation: arm_r (-20..+24/+8, hand_r +6), arm_l (+88/+20, hand_l -8 -> ZERO bulge/clip!)
    a.rot_seq("arm_r_upper", [(0.0, 0.0), (0.16, -20.0), (0.28, 12.0), (0.44, 24.0, "linear"), (0.58, 24.0), (0.72, 18.0), (D, 0.0)])
    a.rot_seq("arm_r_forearm", [(0.0, 0.0), (0.16, -10.0), (0.28, 4.0), (0.44, 8.0, "linear"), (0.58, 8.0), (0.72, 6.0), (D, 0.0)])
    a.rot_seq("hand_r", [(0.0, 0.0), (0.44, 6.0), (0.72, 4.0), (D, 0.0)])

    a.rot_seq("arm_l_upper", [(0.0, 0.0), (0.16, 64.0), (0.28, 32.0), (0.44, 90.0, "linear"), (0.58, 90.0), (0.72, 74.0), (D, 0.0)])
    a.rot_seq("arm_l_forearm", [(0.0, 0.0), (0.16, 18.0), (0.28, 12.0), (0.44, 20.0, "linear"), (0.58, 20.0), (0.72, 16.0), (D, 0.0)])
    a.rot_seq("hand_l", [(0.0, 0.0), (0.44, -8.0), (0.72, -6.0), (D, 0.0)])

    a.rot_seq("ear_cat_r", [(0.0, 0.0), (0.16, 12.0), (0.44, -10.0), (D, 0.0)])
    a.rot_seq("ear_cat_l", [(0.0, 0.0), (0.16, -12.0), (0.44, 10.0), (D, 0.0)])
    a.rot_seq("hair_back_root", [(0.0, 0.0), (0.16, -12.0), (0.44, 22.0), (0.72, 8.0), (D, 0.0)])

    a.trans_seq("star_orb_left", [(0.0, 0.0, 0.0), (0.24, -110.0, 88.0), (0.44, 255.0, -72.0), (0.72, 155.0, 95.0), (D, 0.0, 0.0)])
    a.trans_seq("star_orb_right", [(0.0, 0.0, 0.0), (0.24, 130.0, -82.0), (0.44, -245.0, 86.0), (0.72, -155.0, -75.0), (D, 0.0, 0.0)])

    # GB-1: Subtle translucent back-layer octagram & helix ONLY (0.28/0.16), foreground vfx_slash_cross REMOVED -> ZERO whiteout over torso OR clones!
    a.vfx_cue("vfx_back_vortex_a", "vfx2_blade_summon_rune", 0.16, 0.50, 0.96, (10.0, 40.0), (25.0, 45.0), rot_in=-30.0, rot_out=150.0, scale_peak=(1.62, 1.48), alpha_peak=0.28)
    a.vfx_cue("vfx_back_vortex_b", "vfx2_twin_helix_ribbon", 0.16, 0.48, 0.94, (-75.0, 15.0), (55.0, 25.0), rot_in=-6.0, rot_out=8.0, scale_peak=(1.62, 1.38), alpha_peak=0.16)
    a.vfx_cue("vfx_shield_wall", "vfx2_shield_hex_barrier", 0.38, 0.58, 0.94, (325.0, 25.0), (355.0, 30.0), scale_peak=(1.22, 1.28), alpha_peak=0.48)
    a.vfx_cue("vfx_star_burst", "vfx_star_burst_4pt", 0.42, 0.56, 0.90, (398.0, 132.0), (428.0, 148.0), rot_in=0.0, rot_out=110.0, scale_peak=(0.78, 0.78), alpha_peak=0.44)

    _add_wind_secondary(a, [(0.16, 16.0), (0.44, -22.0), (0.74, 12.0)], scale_mag=1.05, lag=0.036)
    return a.to_json()


def build_all_animations() -> Dict[str, dict]:
    """Build all 17 Gate-A-approved Spine 4.2.43 animations (7 official + 10 Phase 1 card actions)."""
    return {
        # 7 Official STS2 Silent animations
        "idle_loop":          _anim_idle_loop(),
        "relaxed_loop":       _anim_relaxed_loop(),
        "low_health_loop":    _anim_low_health_loop(),
        "attack":             _anim_attack(),
        "cast":               _anim_cast(),
        "hurt":               _anim_hurt(),
        "die":                _anim_die(),
        # 10 Phase 1 Exclusive Card Action animations
        "card_strike":        _anim_card_strike(),
        "card_defend":        _anim_card_defend(),
        "card_neutralize":    _anim_card_neutralize(),
        "card_survivor":      _anim_card_survivor(),
        "card_shiv":          _anim_card_shiv(),
        "card_blade_dance":   _anim_card_blade_dance(),
        "card_deadly_poison": _anim_card_deadly_poison(),
        "card_acrobatics":    _anim_card_acrobatics(),
        "card_backflip":      _anim_card_backflip(),
        "card_after_image":   _anim_card_after_image(),
    }
