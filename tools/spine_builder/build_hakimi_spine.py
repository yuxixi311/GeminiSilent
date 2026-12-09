"""
Flagship Procedural Spine 4.2.43 Rig Builder for Hakimi (GeminiSilent Gate #2C).

Consumes the READ-ONLY locked Gate #2B+ 75-part pure-art dual-system assets
(D-007, Round 50 QA APPROVE + user sign-off):
  - work/gate2b_parts/parts_manifest.json (75 pure-art parts)
  - work/gate2b_parts/atlas/hakimi_parts_atlas.png (4096x2048 lossless)
  - work/gate2b_parts/atlas/hakimi_parts_atlas_normal.png (4096x2048 1:1 tangent normal)

Outputs production Spine 4.2.43 skeleton resources into:
  godot/GeminiSilent/gemini_silent/skeleton/
    - hakimi.png (+ lossless .import)
    - hakimi_normal.png (+ lossless neutral-preserving .import)
    - hakimi.atlas (75/75 regions)
    - hakimi.spine-json (82 bones, 2-Bone IK legs + foot level constraints,
      9 weighted multi-bone meshes, 2 convex eye clipping masks, pure-art
      dual-system face, 4 hand poses, dual-mount potion flask, 2 floating
      3D star orbs, 7 cel VFX slots, 4 rim-light events, 17 animations)
    - hakimi_skel_data.tres

Dependencies: Python stdlib + Pillow + NumPy ONLY (matches build_and_deploy.ps1).
"""

from __future__ import annotations

import hashlib
import json
import math
import shutil
import sys
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

import numpy as np
from PIL import Image

# Ensure sibling module import works whether run as script or via uv
SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from hakimi_animations import ALL_SPINE_EVENTS, MICRO_SLOTS, build_all_animations

REPO_ROOT = SCRIPT_DIR.parents[1]
GATE2B_DIR = REPO_ROOT / "work" / "gate2b_parts"
MANIFEST_PATH = GATE2B_DIR / "parts_manifest.json"
ATLAS_SRC_PNG = GATE2B_DIR / "atlas" / "hakimi_parts_atlas.png"
ATLAS_SRC_NORMAL = GATE2B_DIR / "atlas" / "hakimi_parts_atlas_normal.png"

VFX_MANIFEST_PATH = REPO_ROOT / "work" / "gate2c_vfx_kit" / "vfx_manifest.json"

OUT_DIR = REPO_ROOT / "godot" / "GeminiSilent" / "gemini_silent" / "skeleton"
OUT_ATLAS_PNG = OUT_DIR / "hakimi.png"
OUT_NORMAL_PNG = OUT_DIR / "hakimi_normal.png"
OUT_VFX_PNG = OUT_DIR / "hakimi_vfx.png"
OUT_ATLAS_TXT = OUT_DIR / "hakimi.atlas"
OUT_SPINE_JSON = OUT_DIR / "hakimi.spine-json"
OUT_SKEL_TRES = OUT_DIR / "hakimi_skel_data.tres"

# Calibrated Spine world scale per Page-2 VFX sprite (character height = 840.0 Spine units)
PAGE2_VFX_WORLD_SCALE: Dict[str, float] = {
    "vfx2_crescent_prismatic_hero": 0.94,
    "vfx2_crescent_violet_cross":   0.92,
    "vfx2_dagger_smear_arc":        0.86,
    "vfx2_shield_prism_4pt":        0.95,
    "vfx2_shield_halo_ring_outer":  0.95,
    "vfx2_shield_hex_barrier":      0.95,
    "vfx2_enemy_claw_sparks":       0.92,
    "vfx2_neutralize_spike_ring":   0.86,
    "vfx2_aura_core_shatter":       0.86,
    "vfx2_star_card_blue_gold":     0.62,
    "vfx2_star_card_dissolve":      0.64,
    "vfx2_card_vortex_ribbon":      0.98,
    "vfx2_crystal_shiv_hero":       0.50,
    "vfx2_shiv_speed_streak":       0.78,
    "vfx2_crescent_moon_easter":    0.70,
    "vfx2_poison_pour_stream":      0.54,
    "vfx2_poison_blade_coat":       0.60,
    "vfx2_poison_nebula_vortex":    0.92,
    "vfx2_backflip_rainbow_arc":    0.92,
    "vfx2_backflip_star_shuriken":  0.86,
    "vfx2_twin_helix_ribbon":       1.02,
    "vfx2_shockwave_ring":          0.88,
    "vfx2_impact_fracture_burst":   0.90,
    "vfx2_speedlines_burst":        1.02,
    "vfx2_sonic_star_ring":         0.86,
    "vfx2_blade_summon_rune":       0.98,
}

# Stage-2 Flagship Production: 100% native 26/26 Page-2 prismatic sprites required (ZERO placeholders!)

# GA-1 Closed Back-layer Page-2 VFX slots (6 slots, strictly BEHIND hair_back_lower_l / hair_back_main!)
PAGE2_BACK_SLOTS: List[Tuple[str, str, Tuple[str, ...]]] = [
    ("vfx_back_speedlines", "additive", ("vfx2_speedlines_burst",)),
    ("vfx_back_vortex_a",   "additive", ("vfx2_backflip_rainbow_arc", "vfx2_card_vortex_ribbon", "vfx2_poison_nebula_vortex", "vfx2_twin_helix_ribbon", "vfx2_blade_summon_rune")),
    ("vfx_back_vortex_b",   "additive", ("vfx2_card_vortex_ribbon", "vfx2_poison_nebula_vortex", "vfx2_backflip_rainbow_arc", "vfx2_twin_helix_ribbon")),
    ("vfx_card_back_01",    "normal",   ("vfx2_star_card_blue_gold",)),
    ("vfx_blade_back_01",   "normal",   ("vfx2_crystal_shiv_hero",)),
    ("vfx_blade_back_02",   "normal",   ("vfx2_crystal_shiv_hero",)),
]

# GA-1 Closed Front-layer Page-2 VFX slots (20 slots; 0 blend conflicts, 0 unused slots, strict Face Clear-Zone!)
PAGE2_FRONT_SLOTS: List[Tuple[str, str, Tuple[str, ...]]] = [
    ("vfx_poison_vortex_front", "additive", ("vfx2_poison_nebula_vortex",)),
    ("vfx_poison_stream",       "normal",   ("vfx2_poison_pour_stream",)),
    ("vfx_poison_blade",        "normal",   ("vfx2_poison_blade_coat",)),
    ("vfx_shield_wall",         "additive", ("vfx2_shield_hex_barrier",)),
    ("vfx_shield_ring",         "additive", ("vfx2_shield_halo_ring_outer",)),
    ("vfx_shield_prism",        "normal",   ("vfx2_shield_prism_4pt", "vfx2_backflip_star_shuriken")),
    ("vfx_shield_sparks",       "additive", ("vfx2_enemy_claw_sparks",)),
    ("vfx_smear_blade",         "additive", ("vfx2_dagger_smear_arc",)),
    ("vfx_slash_cross",         "additive", ("vfx2_crescent_violet_cross", "vfx2_twin_helix_ribbon", "vfx2_sonic_star_ring")),
    ("vfx_slash_hero",          "additive", ("vfx2_crescent_prismatic_hero", "vfx2_sonic_star_ring")),
    ("vfx_impact_ring",         "additive", ("vfx2_shockwave_ring", "vfx2_neutralize_spike_ring", "vfx2_sonic_star_ring", "vfx2_shield_halo_ring_outer")),
    ("vfx_impact_shatter",      "normal",   ("vfx2_aura_core_shatter",)),
    ("vfx_impact_flash",        "additive", ("vfx2_impact_fracture_burst",)),
    ("vfx_moon_easter",         "normal",   ("vfx2_crescent_moon_easter",)),
    ("vfx_streak_01",           "additive", ("vfx2_shiv_speed_streak",)),
    ("vfx_blade_01",            "normal",   ("vfx2_crystal_shiv_hero",)),
    ("vfx_blade_02",            "normal",   ("vfx2_crystal_shiv_hero",)),
    ("vfx_blade_03",            "normal",   ("vfx2_crystal_shiv_hero",)),
    ("vfx_blade_04",            "normal",   ("vfx2_crystal_shiv_hero",)),
    ("vfx_card_01",             "normal",   ("vfx2_star_card_blue_gold", "vfx2_star_card_dissolve")),
    ("vfx_card_02",             "normal",   ("vfx2_star_card_blue_gold", "vfx2_star_card_dissolve")),
    ("vfx_card_04",             "normal",   ("vfx2_star_card_blue_gold", "vfx2_star_card_dissolve")),
]

# Exact combat stature anchor: feet at y=0, ear tip at y=840.0 -> 0.29x = ~244px (matches STS2 Silent)
TARGET_SPINE_HEIGHT = 840.0
Y_TOP_PX = 134.0       # Top of ear_cat_r on 2304x2304 canvas
Y_GROUND_PX = 2218.0   # Sole of foreground foot_r_shoe -> y = 0.0 in Spine world
X_ORIGIN_PX = 1150.0   # Center of gravity between planted feet
S_WORLD = TARGET_SPINE_HEIGHT / (Y_GROUND_PX - Y_TOP_PX)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def px_to_world(px: float, py: float) -> Tuple[float, float]:
    """Convert 2304x2304 canvas pixel (Y-down) to Spine 4.2 world coordinate (+X right, +Y up)."""
    return ((px - X_ORIGIN_PX) * S_WORLD, (Y_GROUND_PX - py) * S_WORLD)


def wrap_deg(deg: float) -> float:
    while deg > 180.0:
        deg -= 360.0
    while deg <= -180.0:
        deg += 360.0
    return deg


def angle_deg(p0: Tuple[float, float], p1: Tuple[float, float]) -> float:
    return math.degrees(math.atan2(p1[1] - p0[1], p1[0] - p0[0]))


def dist2d(p0: Tuple[float, float], p1: Tuple[float, float]) -> float:
    return math.hypot(p1[0] - p0[0], p1[1] - p0[1])


def _rot2d(x: float, y: float, deg: float) -> Tuple[float, float]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (x * c - y * s, x * s + y * c)


# =============================================================================
# 1. Exact 82-Bone Hierarchy Builder (Setup-Pose World Transform Tracker)
# =============================================================================

class SkeletonRigBuilder:
    def __init__(self) -> None:
        self.bones_json: List[dict] = []
        self.bone_idx: Dict[str, int] = {}
        self.world_pos: Dict[str, Tuple[float, float]] = {}
        self.world_rot: Dict[str, float] = {}
        self.bone_len: Dict[str, float] = {}
        self.bone_tip_world: Dict[str, Tuple[float, float]] = {}

    def add_bone_world(
        self,
        name: str,
        parent: Optional[str],
        world_xy: Tuple[float, float],
        world_rot_deg: float = 0.0,
        length: float = 0.0,
        tip_world: Optional[Tuple[float, float]] = None,
    ) -> None:
        idx = len(self.bones_json)
        self.bone_idx[name] = idx
        wx, wy = world_xy
        self.world_pos[name] = (wx, wy)
        self.world_rot[name] = world_rot_deg
        self.bone_len[name] = length
        if tip_world is not None:
            self.bone_tip_world[name] = tip_world
        elif length > 0.0:
            dx, dy = _rot2d(length, 0.0, world_rot_deg)
            self.bone_tip_world[name] = (wx + dx, wy + dy)
        else:
            self.bone_tip_world[name] = (wx, wy)

        if parent is None:
            b: dict = {"name": name}
            if abs(wx) > 1e-4:
                b["x"] = round(wx, 3)
            if abs(wy) > 1e-4:
                b["y"] = round(wy, 3)
            if abs(world_rot_deg) > 1e-4:
                b["rotation"] = round(world_rot_deg, 3)
            if length > 0.0:
                b["length"] = round(length, 3)
            self.bones_json.append(b)
            return

        px, py = self.world_pos[parent]
        pr = self.world_rot[parent]
        lx, ly = _rot2d(wx - px, wy - py, -pr)
        lrot = wrap_deg(world_rot_deg - pr)

        b = {"name": name, "parent": parent}
        if abs(lx) > 1e-4:
            b["x"] = round(lx, 3)
        if abs(ly) > 1e-4:
            b["y"] = round(ly, 3)
        if abs(lrot) > 1e-4:
            b["rotation"] = round(lrot, 3)
        if length > 0.0:
            b["length"] = round(length, 3)
        self.bones_json.append(b)

    def add_bone_px(
        self,
        name: str,
        parent: Optional[str],
        px_xy: Tuple[float, float],
        world_rot_deg: float = 0.0,
        length_world: float = 0.0,
        tip_px: Optional[Tuple[float, float]] = None,
    ) -> None:
        wxy = px_to_world(px_xy[0], px_xy[1])
        tw = px_to_world(tip_px[0], tip_px[1]) if tip_px is not None else None
        if tw is not None and length_world <= 0.0:
            length_world = dist2d(wxy, tw)
        self.add_bone_world(name, parent, wxy, world_rot_deg, length_world, tw)

    def add_chain_px(
        self,
        names: Sequence[str],
        root_parent: str,
        points_px: Sequence[Tuple[float, float]],
    ) -> None:
        """Add an unrotated-world-space flexible chain along sampled canvas centerline points (length tracks segment)."""
        assert len(points_px) == len(names) + 1
        parent = root_parent
        for i, name in enumerate(names):
            p0 = points_px[i]
            p1 = points_px[i + 1]
            w0 = px_to_world(p0[0], p0[1])
            w1 = px_to_world(p1[0], p1[1])
            # Keep flexible chain bones at world rotation 0.0 so positive/negative anim rotations are intuitive & uniform!
            self.add_bone_world(name, parent, w0, world_rot_deg=0.0, length=dist2d(w0, w1), tip_world=w1)
            parent = name

    def world_to_local(self, bone: str, wx: float, wy: float) -> Tuple[float, float]:
        bx, by = self.world_pos[bone]
        br = self.world_rot[bone]
        return _rot2d(wx - bx, wy - by, -br)

    def region_attachment(
        self,
        part: dict,
        bone: str,
        override_world_center: Optional[Tuple[float, float]] = None,
        override_rot_deg: float = 0.0,
        scale_mult: float = 1.0,
    ) -> dict:
        x0, y0, x1, y1 = part["canvas_bbox"]
        if override_world_center is None:
            cx, cy = px_to_world(0.5 * (x0 + x1), 0.5 * (y0 + y1))
        else:
            cx, cy = override_world_center
        w = (x1 - x0) * S_WORLD * scale_mult
        h = (y1 - y0) * S_WORLD * scale_mult
        lx, ly = self.world_to_local(bone, cx, cy)
        lrot = wrap_deg(override_rot_deg - self.world_rot[bone])
        att: dict = {
            "x": round(lx, 3),
            "y": round(ly, 3),
            "width": round(w, 3),
            "height": round(h, 3),
        }
        if abs(lrot) > 1e-4:
            att["rotation"] = round(lrot, 3)
        return att


# =============================================================================
# 2. Pure-NumPy Smooth Multi-Bone Weighted Mesh Builder (Zero SciPy!)
# =============================================================================

def _dist_point_to_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    vx, vy = bx - ax, by - ay
    seg_len2 = vx * vx + vy * vy
    if seg_len2 < 1e-9:
        return math.hypot(px - ax, py - ay)
    t = ((px - ax) * vx + (py - ay) * vy) / seg_len2
    t = max(0.0, min(1.0, t))
    proj_x, proj_y = ax + t * vx, ay + t * vy
    return math.hypot(px - proj_x, py - proj_y)


def build_weighted_mesh_attachment(
    rig: SkeletonRigBuilder,
    part: dict,
    bone_names: Sequence[str],
    nx: int,
    ny: int,
    sigma_scale: float = 0.72,
    max_influences: int = 3,
    left_clip_x_fn=None,
) -> Tuple[dict, int, int]:
    """
    Build a Spine 4.2 weighted mesh attachment covering the full part bbox with
    exact perimeter hull ordering and smooth Gaussian bone-segment skinning.
    Returns (attachment_dict, vertex_count, triangle_count).
    """
    x0, y0, x1, y1 = part["canvas_bbox"]
    pw = float(x1 - x0)
    ph = float(y1 - y0)
    world_w = pw * S_WORLD
    world_h = ph * S_WORLD

    # Order vertices: perimeter boundary FIRST (CCW) so hull = 2*(nx + ny), then interior
    grid_to_vid: Dict[Tuple[int, int], int] = {}
    vid_to_ij: List[Tuple[int, int]] = []

    def reg(i: int, j: int) -> None:
        if (i, j) not in grid_to_vid:
            grid_to_vid[(i, j)] = len(vid_to_ij)
            vid_to_ij.append((i, j))

    # Top edge (j=0, i=0..nx), right edge (i=nx, j=1..ny), bottom edge (j=ny, i=nx-1..0), left edge (i=0, j=ny-1..1)
    for i in range(nx + 1):
        reg(i, 0)
    for j in range(1, ny + 1):
        reg(nx, j)
    for i in range(nx - 1, -1, -1):
        reg(i, ny)
    for j in range(ny - 1, 0, -1):
        reg(0, j)
    hull_count = len(vid_to_ij)

    # Interior vertices
    for j in range(1, ny):
        for i in range(1, nx):
            reg(i, j)

    # Build triangles cleanly across every grid cell
    triangles: List[int] = []
    for j in range(ny):
        for i in range(nx):
            v00 = grid_to_vid[(i, j)]
            v10 = grid_to_vid[(i + 1, j)]
            v01 = grid_to_vid[(i, j + 1)]
            v11 = grid_to_vid[(i + 1, j + 1)]
            if (i + j) % 2 == 0:
                triangles.extend([v00, v10, v11, v00, v11, v01])
            else:
                triangles.extend([v00, v10, v01, v10, v11, v01])

    # Precompute bone segments in Spine world space
    segments: List[Tuple[int, str, float, float, float, float]] = []
    seg_lengths: List[float] = []
    for bn in bone_names:
        ax, ay = rig.world_pos[bn]
        bx, by = rig.bone_tip_world[bn]
        segments.append((rig.bone_idx[bn], bn, ax, ay, bx, by))
        seg_lengths.append(max(12.0, math.hypot(bx - ax, by - ay)))

    avg_seg = sum(seg_lengths) / max(1, len(seg_lengths))
    sigma = max(24.0, avg_seg * sigma_scale)

    uvs: List[float] = []
    vertices: List[float] = []
    for i, j in vid_to_ij:
        v = j / float(ny)
        py = y0 + v * ph
        if left_clip_x_fn is not None:
            x_min_row = max(float(x0), min(float(x1) - 10.0, float(left_clip_x_fn(py))))
            px = x_min_row + (i / float(nx)) * (float(x1) - x_min_row)
            u = (px - x0) / pw
        else:
            u = i / float(nx)
            px = x0 + u * pw
        uvs.append(round(u, 5))
        uvs.append(round(v, 5))
        wx, wy = px_to_world(px, py)

        # Compute Gaussian influence weights against every bone segment
        scored: List[Tuple[float, int, str]] = []
        for bidx, bn, ax, ay, bx, by in segments:
            d = _dist_point_to_segment(wx, wy, ax, ay, bx, by)
            w = math.exp(-((d / sigma) ** 2))
            scored.append((w, bidx, bn))
        scored.sort(key=lambda item: item[0], reverse=True)
        top = [item for item in scored[:max_influences] if item[0] >= 1e-4]
        if not top:
            top = [scored[0]]
        wsum = sum(item[0] for item in top)
        if wsum <= 0.0:
            top = [(1.0, scored[0][1], scored[0][2])]
            wsum = 1.0

        vertices.append(len(top))
        for w_raw, bidx, bn in top:
            lx, ly = rig.world_to_local(bn, wx, wy)
            vertices.append(bidx)
            vertices.append(round(lx, 3))
            vertices.append(round(ly, 3))
            vertices.append(round(w_raw / wsum, 5))

    att = {
        "type": "mesh",
        "uvs": uvs,
        "triangles": triangles,
        "vertices": vertices,
        "hull": hull_count,
        "width": round(world_w, 3),
        "height": round(world_h, 3),
    }
    return att, len(vid_to_ij), len(triangles) // 3


def build_knee_mesh_attachment(
    rig: SkeletonRigBuilder,
    part: dict,
    thigh_bone: str,
    shin_bone: str,
    knee_world: Tuple[float, float],
    hip_world: Tuple[float, float],
    ankle_world: Tuple[float, float],
    nx: int = 8,
    ny: int = 14,
    band_world: float = 24.0,
) -> Tuple[dict, int, int]:
    """
    Build a smooth 2-bone knee-transition weighted mesh (`type: mesh`) for leg thigh/shin parts.
    Both thigh and shin share the EXACT SAME smoothstep(w_thigh, w_shin) field across the knee cap
    (+-band_world strictly inside bare skin, preserving 100% rigid thigh garter and lower socks),
    eliminating knee-cap pop-out bumps on straight legs AND separation steps on deep flexion!
    """
    x0, y0, x1, y1 = part["canvas_bbox"]
    pw = float(x1 - x0)
    ph = float(y1 - y0)
    world_w = pw * S_WORLD
    world_h = ph * S_WORLD

    # Unit vector along leg bisector pointing DOWN from thigh -> knee -> ankle
    v1x, v1y = knee_world[0] - hip_world[0], knee_world[1] - hip_world[1]
    l1 = max(1e-5, math.hypot(v1x, v1y))
    v2x, v2y = ankle_world[0] - knee_world[0], ankle_world[1] - knee_world[1]
    l2 = max(1e-5, math.hypot(v2x, v2y))
    ux, uy = (v1x / l1 + v2x / l2), (v1y / l1 + v2y / l2)
    ul = max(1e-5, math.hypot(ux, uy))
    ux, uy = ux / ul, uy / ul

    grid_to_vid: Dict[Tuple[int, int], int] = {}
    vid_to_ij: List[Tuple[int, int]] = []

    def reg(i: int, j: int) -> None:
        if (i, j) not in grid_to_vid:
            grid_to_vid[(i, j)] = len(vid_to_ij)
            vid_to_ij.append((i, j))

    for i in range(nx + 1):
        reg(i, 0)
    for j in range(1, ny + 1):
        reg(nx, j)
    for i in range(nx - 1, -1, -1):
        reg(i, ny)
    for j in range(ny - 1, 0, -1):
        reg(0, j)
    hull_count = len(vid_to_ij)
    for j in range(1, ny):
        for i in range(1, nx):
            reg(i, j)

    triangles: List[int] = []
    for j in range(ny):
        for i in range(nx):
            v00 = grid_to_vid[(i, j)]
            v10 = grid_to_vid[(i + 1, j)]
            v01 = grid_to_vid[(i, j + 1)]
            v11 = grid_to_vid[(i + 1, j + 1)]
            if (i + j) % 2 == 0:
                triangles.extend([v00, v10, v11, v00, v11, v01])
            else:
                triangles.extend([v00, v10, v01, v10, v11, v01])

    idx_t = rig.bone_idx[thigh_bone]
    idx_s = rig.bone_idx[shin_bone]
    kx, ky = knee_world

    uvs: List[float] = []
    vertices: List[float] = []
    for i, j in vid_to_ij:
        u = i / float(nx)
        v = j / float(ny)
        uvs.append(round(u, 5))
        uvs.append(round(v, 5))

        wx, wy = px_to_world(x0 + u * pw, y0 + v * ph)
        # Signed projection along leg downward axis relative to calibrated knee center
        s = (wx - kx) * ux + (wy - ky) * uy
        # Smoothstep [0..1] over [-band_world, +band_world] -> 50/50 at exact knee center
        t_lin = max(0.0, min(1.0, (s + band_world) / (2.0 * band_world)))
        w_shin = t_lin * t_lin * (3.0 - 2.0 * t_lin)
        w_thigh = 1.0 - w_shin

        if w_shin <= 0.002:
            lx, ly = rig.world_to_local(thigh_bone, wx, wy)
            vertices.extend([1, idx_t, round(lx, 3), round(ly, 3), 1.0])
        elif w_thigh <= 0.002:
            lx, ly = rig.world_to_local(shin_bone, wx, wy)
            vertices.extend([1, idx_s, round(lx, 3), round(ly, 3), 1.0])
        else:
            ltx, lty = rig.world_to_local(thigh_bone, wx, wy)
            lsx, lsy = rig.world_to_local(shin_bone, wx, wy)
            vertices.extend([
                2,
                idx_t, round(ltx, 3), round(lty, 3), round(w_thigh, 5),
                idx_s, round(lsx, 3), round(lsy, 3), round(w_shin, 5),
            ])

    att = {
        "type": "mesh",
        "uvs": uvs,
        "triangles": triangles,
        "vertices": vertices,
        "hull": hull_count,
        "width": round(world_w, 3),
        "height": round(world_h, 3),
    }
    return att, len(vid_to_ij), len(triangles) // 3


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    if abs(edge1 - edge0) < 1e-6:
        return 1.0 if x >= edge1 else 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def _build_grid_mesh_from_weights(
    rig: SkeletonRigBuilder,
    part: dict,
    nx: int,
    ny: int,
    weight_fn,
) -> Tuple[dict, int, int]:
    """Generic CCW-perimeter grid weighted mesh builder taking weight_fn(px, py, wx, wy) -> List[(bone_name, weight)]."""
    x0, y0, x1, y1 = part["canvas_bbox"]
    pw = float(x1 - x0)
    ph = float(y1 - y0)
    world_w = pw * S_WORLD
    world_h = ph * S_WORLD

    grid_to_vid: Dict[Tuple[int, int], int] = {}
    vid_to_ij: List[Tuple[int, int]] = []

    def reg(i: int, j: int) -> None:
        if (i, j) not in grid_to_vid:
            grid_to_vid[(i, j)] = len(vid_to_ij)
            vid_to_ij.append((i, j))

    for i in range(nx + 1):
        reg(i, 0)
    for j in range(1, ny + 1):
        reg(nx, j)
    for i in range(nx - 1, -1, -1):
        reg(i, ny)
    for j in range(ny - 1, 0, -1):
        reg(0, j)
    hull_count = len(vid_to_ij)
    for j in range(1, ny):
        for i in range(1, nx):
            reg(i, j)

    triangles: List[int] = []
    for j in range(ny):
        for i in range(nx):
            v00 = grid_to_vid[(i, j)]
            v10 = grid_to_vid[(i + 1, j)]
            v01 = grid_to_vid[(i, j + 1)]
            v11 = grid_to_vid[(i + 1, j + 1)]
            if (i + j) % 2 == 0:
                triangles.extend([v00, v10, v11, v00, v11, v01])
            else:
                triangles.extend([v00, v10, v01, v10, v11, v01])

    uvs: List[float] = []
    vertices: List[float] = []
    for i, j in vid_to_ij:
        u = i / float(nx)
        v = j / float(ny)
        uvs.append(round(u, 5))
        uvs.append(round(v, 5))
        px = x0 + u * pw
        py = y0 + v * ph
        wx, wy = px_to_world(px, py)

        raw_w = [(bn, float(w)) for bn, w in weight_fn(px, py, wx, wy) if float(w) > 0.002]
        if not raw_w:
            raise ValueError(f"Empty bone weights on {part['name']} at ({px:.1f},{py:.1f})")
        # Merge duplicate bone entries & normalize strictly to 1.0
        merged: Dict[str, float] = {}
        for bn, w in raw_w:
            merged[bn] = merged.get(bn, 0.0) + w
        items = sorted(merged.items(), key=lambda kv: kv[1], reverse=True)[:3]
        wsum = sum(w for _, w in items)
        vertices.append(len(items))
        for bn, w in items:
            lx, ly = rig.world_to_local(bn, wx, wy)
            vertices.extend([rig.bone_idx[bn], round(lx, 3), round(ly, 3), round(w / wsum, 5)])

    att = {
        "type": "mesh",
        "uvs": uvs,
        "triangles": triangles,
        "vertices": vertices,
        "hull": hull_count,
        "width": round(world_w, 3),
        "height": round(world_h, 3),
    }
    return att, len(vid_to_ij), len(triangles) // 3


def build_crown_locked_hair_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    hair_bones: Sequence[str],
    nx: int = 14,
    ny: int = 14,
    sigma_scale: float = 0.78,
) -> Tuple[dict, int, int]:
    """
    Root-fix for bend-over head/ear hair gap: locks upper skull-contact crown (y_px < 520, x_px > 960)
    100% to `head` bone with smooth falloff into the 7 flowing back-hair bones!
    """
    segments = []
    seg_lens = []
    for bn in hair_bones:
        ax, ay = rig.world_pos[bn]
        bx, by = rig.bone_tip_world[bn]
        segments.append((bn, ax, ay, bx, by))
        seg_lens.append(max(12.0, math.hypot(bx - ax, by - ay)))
    sigma = max(24.0, (sum(seg_lens) / len(seg_lens)) * sigma_scale)

    def _w(px: float, py: float, wx: float, wy: float):
        # 1.0 welded to head across top skull/bun/ear/neck crown, smooth fade into cascading waterfall!
        wy_crown = 1.0 - _smoothstep(505.0, 655.0, py)
        wx_crown = _smoothstep(820.0, 995.0, px)
        w_head = wy_crown * wx_crown
        if w_head >= 0.998:
            return [("head", 1.0)]
        scored = []
        for bn, ax, ay, bx, by in segments:
            d = _dist_point_to_segment(wx, wy, ax, ay, bx, by)
            scored.append((math.exp(-((d / sigma) ** 2)), bn))
        scored.sort(reverse=True)
        max_h = 2 if w_head > 0.002 else 3
        top = [(bn, w) for w, bn in scored[:max_h] if w >= 1e-4] or [(scored[0][1], 1.0)]
        hsum = sum(w for _, w in top)
        out = [(bn, (1.0 - w_head) * (w / hsum)) for bn, w in top]
        if w_head > 0.002:
            out.append(("head", w_head))
        return out

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


def build_root_locked_ear_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    ear_bone: str,
    root_px: Tuple[float, float],
    tip_px: Tuple[float, float],
    blend_len_px: float,
    nx: int = 6,
    ny: int = 10,
) -> Tuple[dict, int, int]:
    """
    2-Bone Root-Locked Soft Cat Ear (`head <-> ear_cat_r/l`):
    Bottom root embedded in skull/hair stays 100% locked to `head`, smoothly ramping to `ear_bone`
    toward mid-ear & tip — 100% ZERO lifted edge or ear-head separation even at extreme airplane-ear!
    """
    dx = tip_px[0] - root_px[0]
    dy = tip_px[1] - root_px[1]
    l = max(1e-5, math.hypot(dx, dy))
    ux, uy = dx / l, dy / l

    def _w(px: float, py: float, _wx: float, _wy: float):
        s = (px - root_px[0]) * ux + (py - root_px[1]) * uy
        w_ear = _smoothstep(0.0, blend_len_px, s)
        return [("head", 1.0 - w_ear), (ear_bone, w_ear)]

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


def build_head_locked_sidelock_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    lock_bones: Sequence[str],
    lock_y_px: float,
    blend_y_px: float,
    nx: int = 6,
    ny: int = 12,
    sigma_scale: float = 0.78,
) -> Tuple[dict, int, int]:
    """
    Head-Locked Front Side-Lock Hair Mesh (fixes hurt right-cheek cut block & vertical ear/jaw slits!):
    Every pixel with py <= lock_y_px (bangs tips, cheek contact, ear/jaw alignment zone) stays 100% welded
    to `head`, smoothly ramping ONLY the free-hanging lower strand (py > lock_y_px) into lock_bones!
    """
    segments = []
    seg_lens = []
    for bn in lock_bones:
        ax, ay = rig.world_pos[bn]
        bx, by = rig.bone_tip_world[bn]
        segments.append((bn, ax, ay, bx, by))
        seg_lens.append(max(12.0, math.hypot(bx - ax, by - ay)))
    sigma = max(20.0, (sum(seg_lens) / len(seg_lens)) * sigma_scale)

    def _w(_px: float, py: float, wx: float, wy: float):
        w_free = _smoothstep(lock_y_px, blend_y_px, py)
        w_head = 1.0 - w_free
        if w_head >= 0.998:
            return [("head", 1.0)]
        scored = []
        for bn, ax, ay, bx, by in segments:
            d = _dist_point_to_segment(wx, wy, ax, ay, bx, by)
            scored.append((math.exp(-((d / sigma) ** 2)), bn))
        scored.sort(reverse=True)
        top = [(bn, w) for w, bn in scored[:2] if w >= 1e-4] or [(scored[0][1], 1.0)]
        hsum = sum(w for _, w in top)
        out = [(bn, w_free * (w / hsum)) for bn, w in top]
        if w_head > 0.002:
            out.append(("head", w_head))
        return out

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


def build_arm_sleeve_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    upper_bone: str,
    forearm_bone: str,
    elbow_px: Tuple[float, float],
    elbow_axis_px: Tuple[float, float],
    elbow_band_px: float,
    include_shoulder: bool = False,
    shoulder_px: Tuple[float, float] = (0.0, 0.0),
    shoulder_axis_px: Tuple[float, float] = (1.0, 0.0),
    shoulder_band_px: float = 34.0,
    nx: int = 8,
    ny: int = 10,
) -> Tuple[dict, int, int]:
    """
    Continuous Shoulder-Elbow-Sleeve weighted mesh (`chest <-> arm_upper <-> arm_forearm`):
    Upper arm and wide forearm sleeve share the EXACT SAME elbow smoothstep field centered at the
    real pixel overlap centroid, while the wrist/lace cuff stays 100% rigid on `forearm_bone`!
    """
    el = max(1e-5, math.hypot(elbow_axis_px[0], elbow_axis_px[1]))
    eux, euy = elbow_axis_px[0] / el, elbow_axis_px[1] / el
    sl = max(1e-5, math.hypot(shoulder_axis_px[0], shoulder_axis_px[1]))
    sux, suy = shoulder_axis_px[0] / sl, shoulder_axis_px[1] / sl

    def _w(px: float, py: float, _wx: float, _wy: float):
        s_el = (px - elbow_px[0]) * eux + (py - elbow_px[1]) * euy
        w_fore = _smoothstep(-elbow_band_px, elbow_band_px, s_el)
        w_up = 1.0 - w_fore
        if include_shoulder:
            s_sh = (px - shoulder_px[0]) * sux + (py - shoulder_px[1]) * suy
            w_chest = 1.0 - _smoothstep(-14.0, shoulder_band_px, s_sh)
            # Keep shoulder and elbow transitions clean & mutually bounded
            w_chest = min(w_chest, w_up)
            w_up = max(0.0, w_up - w_chest)
            return [("chest", w_chest), (upper_bone, w_up), (forearm_bone, w_fore)]
        return [(upper_bone, w_up), (forearm_bone, w_fore)]

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


def build_knee_ankle_shin_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    thigh_bone: str,
    shin_bone: str,
    foot_bone: str,
    knee_world: Tuple[float, float],
    hip_world: Tuple[float, float],
    ankle_world: Tuple[float, float],
    ankle_overlap_px: Tuple[float, float],
    knee_band_world: float = 30.0,
    ankle_band_px: float = 18.0,
    nx: int = 8,
    ny: int = 16,
) -> Tuple[dict, int, int]:
    """
    3-Bone Knee-and-Ankle Smooth Leg Mesh (`thigh <-> shin <-> foot`):
    Preserves the exact approved R51-D2 seamless knee transition AND shares an identical smoothstep
    ankle transition across the sock-shoe cuff with `foot_*_shoe` — ZERO ankle crack even at -48 deg!
    """
    v1x, v1y = knee_world[0] - hip_world[0], knee_world[1] - hip_world[1]
    l1 = max(1e-5, math.hypot(v1x, v1y))
    v2x, v2y = ankle_world[0] - knee_world[0], ankle_world[1] - knee_world[1]
    l2 = max(1e-5, math.hypot(v2x, v2y))
    kux, kuy = (v1x / l1 + v2x / l2), (v1y / l1 + v2y / l2)
    kl = max(1e-5, math.hypot(kux, kuy))
    kux, kuy = kux / kl, kuy / kl

    # Shin-down unit vector in canvas pixel space (+Y down)
    spx, spy = v2x / l2, -v2y / l2

    def _w(px: float, py: float, wx: float, wy: float):
        sk = (wx - knee_world[0]) * kux + (wy - knee_world[1]) * kuy
        w_thigh = 1.0 - _smoothstep(-knee_band_world, knee_band_world, sk)
        sa = (px - ankle_overlap_px[0]) * spx + (py - ankle_overlap_px[1]) * spy
        w_foot = _smoothstep(-ankle_band_px, ankle_band_px, sa)
        w_shin = max(0.0, 1.0 - w_thigh - w_foot)
        return [(thigh_bone, w_thigh), (shin_bone, w_shin), (foot_bone, w_foot)]

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


def build_ankle_shoe_mesh(
    rig: SkeletonRigBuilder,
    part: dict,
    shin_bone: str,
    foot_bone: str,
    knee_world: Tuple[float, float],
    ankle_world: Tuple[float, float],
    ankle_overlap_px: Tuple[float, float],
    ankle_band_px: float = 18.0,
    nx: int = 6,
    ny: int = 8,
) -> Tuple[dict, int, int]:
    """
    2-Bone Smooth Ankle Shoe Mesh (`shin <-> foot`):
    Upper shoe collar shares exact smoothstep ankle blend with `leg_*_shin_sock`, while shoe body & sole stay 100% rigid!
    """
    v2x, v2y = ankle_world[0] - knee_world[0], ankle_world[1] - knee_world[1]
    l2 = max(1e-5, math.hypot(v2x, v2y))
    spx, spy = v2x / l2, -v2y / l2

    def _w(px: float, py: float, _wx: float, _wy: float):
        sa = (px - ankle_overlap_px[0]) * spx + (py - ankle_overlap_px[1]) * spy
        w_foot = _smoothstep(-ankle_band_px, ankle_band_px, sa)
        return [(shin_bone, 1.0 - w_foot), (foot_bone, w_foot)]

    return _build_grid_mesh_from_weights(rig, part, nx, ny, _w)


# =============================================================================
# 3. Convex Hull Eye-Clipping Polygon Extractor (Zero Self-Intersection!)
# =============================================================================

def _convex_hull_2d(pts: List[Tuple[float, float]]) -> List[Tuple[float, float]]:
    """Andrew's monotone chain 2D convex hull in CCW order."""
    pts = sorted(set(pts))
    if len(pts) <= 2:
        return pts

    def cross(o: Tuple[float, float], a: Tuple[float, float], b: Tuple[float, float]) -> float:
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower: List[Tuple[float, float]] = []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    upper: List[Tuple[float, float]] = []
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def build_eye_clipping_attachment(
    rig: SkeletonRigBuilder,
    sclera_part: dict,
    lid_bone: str,
    end_slot: str,
    dilate_px: float = 0.8,
) -> dict:
    """Trace an exact convex polygon around eye_*_white.png alpha >= 110 for Spine 4.2 clipping."""
    img_path = GATE2B_DIR / sclera_part["file"]
    arr = np.array(Image.open(img_path).convert("RGBA"))
    ys, xs = np.where(arr[:, :, 3] >= 110)
    x0, y0, _, _ = sclera_part["canvas_bbox"]

    raw_pts = [(float(x0 + x), float(y0 + y)) for x, y in zip(xs.tolist(), ys.tolist())]
    hull_px = _convex_hull_2d(raw_pts)

    # Slightly expand convex hull radially outward by dilate_px for crisp subpixel anti-aliased clipping
    cx = sum(p[0] for p in hull_px) / len(hull_px)
    cy = sum(p[1] for p in hull_px) / len(hull_px)
    verts_local: List[float] = []
    # Note: px_to_world flips Y, so reverse hull_px to keep CCW orientation in Spine +Y-up space!
    for px, py in reversed(hull_px):
        dx, dy = px - cx, py - cy
        d = max(1e-5, math.hypot(dx, dy))
        epx = px + (dx / d) * dilate_px
        epy = py + (dy / d) * dilate_px
        wx, wy = px_to_world(epx, epy)
        lx, ly = rig.world_to_local(lid_bone, wx, wy)
        verts_local.append(round(lx, 3))
        verts_local.append(round(ly, 3))

    return {
        "type": "clipping",
        "end": end_slot,
        "vertexCount": len(hull_px),
        "vertices": verts_local,
    }


# =============================================================================
# 4. Godot .import, Spine .atlas & .tres Writers
# =============================================================================

def write_png_import(png_path: Path, uid: str, fix_alpha_border: bool) -> None:
    """Write Godot 4.5.1 lossless texture .import preserving existing UID and neutral normals."""
    imp_path = Path(str(png_path) + ".import")
    existing_dest = None
    existing_uid = uid
    if imp_path.exists():
        txt = imp_path.read_text(encoding="utf-8", errors="ignore")
        for line in txt.splitlines():
            if line.startswith('uid="'):
                existing_uid = line.split('"')[1]
            elif line.startswith('path="'):
                existing_dest = line.split('"')[1]

    rel_res = f"res://gemini_silent/skeleton/{png_path.name}"
    ctex_hash = hashlib.md5(rel_res.encode("utf-8")).hexdigest()
    dest_path = existing_dest or f"res://.godot/imported/{png_path.name}-{ctex_hash}.ctex"

    content = (
        "[remap]\n\n"
        'importer="texture"\n'
        'type="CompressedTexture2D"\n'
        f'uid="{existing_uid}"\n'
        f'path="{dest_path}"\n'
        "metadata={\n"
        '"vram_texture": false\n'
        "}\n\n"
        "[deps]\n\n"
        f'source_file="{rel_res}"\n'
        f'dest_files=["{dest_path}"]\n\n'
        "[params]\n\n"
        "compress/mode=0\n"
        "compress/high_quality=false\n"
        "compress/lossy_quality=0.7\n"
        "compress/uastc_level=0\n"
        "compress/rdo_quality_loss=0.0\n"
        "compress/hdr_compression=1\n"
        "compress/normal_map=0\n"
        "compress/channel_pack=0\n"
        "mipmaps/generate=false\n"
        "mipmaps/limit=-1\n"
        "roughness/mode=0\n"
        'roughness/src_normal=""\n'
        "process/channel_remap/red=0\n"
        "process/channel_remap/green=1\n"
        "process/channel_remap/blue=2\n"
        "process/channel_remap/alpha=3\n"
        f"process/fix_alpha_border={'true' if fix_alpha_border else 'false'}\n"
        "process/premult_alpha=false\n"
        "process/normal_map_invert_y=false\n"
        "process/hdr_as_srgb=false\n"
        "process/hdr_clamp_exposure=false\n"
        "process/size_limit=0\n"
        "detect_3d/compress_to=1\n"
    )
    imp_path.write_text(content, encoding="utf-8", newline="\n")


def write_spine_atlas(manifest: dict, vfx_manifest: dict, out_path: Path) -> None:
    aw, ah = manifest["atlas"]["size_wh"]
    lines = [
        "hakimi.png",
        f"size: {aw}, {ah}",
        "filter: Linear, Linear",
        "pma: false",
    ]
    for p in manifest["parts"]:
        x, y, w, h = p["atlas_xywh"]
        lines.append(p["name"])
        lines.append(f"  bounds: {x}, {y}, {w}, {h}")

    # Append Page 2 (hakimi_vfx.png, 2048x2048, 24 prismatic VFX sprites) separated by blank line!
    vw, vh = vfx_manifest["size_wh"]
    lines.append("")
    lines.append(vfx_manifest["atlas_file"])
    lines.append(f"size: {vw}, {vh}")
    lines.append("filter: Linear, Linear")
    lines.append("pma: false")
    for sp in vfx_manifest["sprites"]:
        x, y, w, h = sp["atlas_xywh"]
        lines.append(sp["name"])
        lines.append(f"  bounds: {x}, {y}, {w}, {h}")

    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def write_skel_data_tres(out_path: Path) -> None:
    """Write SpineSkeletonDataResource with crisp STS2 mixes for combat & card animations."""
    mixes = [
        ("hurt", "hurt", 0.0),
        ("hurt", "die", 0.0),
        ("idle_loop", "hurt", 0.02),
        ("low_health_loop", "hurt", 0.02),
        ("attack", "idle_loop", 0.08),
        ("cast", "idle_loop", 0.08),
        ("idle_loop", "attack", 0.04),
        ("idle_loop", "cast", 0.04),
        ("idle_loop", "low_health_loop", 0.14),
        ("low_health_loop", "idle_loop", 0.14),
    ]
    sub_blocks = []
    sub_refs = []
    for idx, (frm, to, mix_v) in enumerate(mixes, start=1):
        sub_id = f"SpineAnimationMix_{idx}"
        block = [f'[sub_resource type="SpineAnimationMix" id="{sub_id}"]', f'from = "{frm}"', f'to = "{to}"']
        if mix_v > 0.0:
            block.append(f"mix = {mix_v}")
        sub_blocks.append("\n".join(block))
        sub_refs.append(f'SubResource("{sub_id}")')

    load_steps = 3 + len(mixes)
    text = (
        f'[gd_resource type="SpineSkeletonDataResource" load_steps={load_steps} format=3]\n\n'
        '[ext_resource type="SpineAtlasResource" path="res://gemini_silent/skeleton/hakimi.atlas" id="1_atlas"]\n'
        '[ext_resource type="SpineSkeletonFileResource" path="res://gemini_silent/skeleton/hakimi.spine-json" id="2_skel"]\n\n'
        + "\n\n".join(sub_blocks)
        + "\n\n[resource]\n"
        'atlas_res = ExtResource("1_atlas")\n'
        'skeleton_file_res = ExtResource("2_skel")\n'
        "default_mix = 0.06\n"
        f"animation_mixes = [{', '.join(sub_refs)}]\n"
    )
    out_path.write_text(text, encoding="utf-8", newline="\n")


# =============================================================================
# 5. Master Skeleton Assembler (82 Bones, 2-Bone IK, 9 Meshes, 2 Clip Masks, 17 Anims)
# =============================================================================

def build_skeleton() -> dict:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    parts: Dict[str, dict] = {p["name"]: p for p in manifest["parts"]}
    assert len(parts) == 75, f"Expected 75 locked Gate #2B+ parts, got {len(parts)}"

    vfx_manifest = json.loads(VFX_MANIFEST_PATH.read_text(encoding="utf-8"))
    vfx_sprites: Dict[str, dict] = {s["name"]: s for s in vfx_manifest["sprites"]}
    assert len(vfx_sprites) == 26, f"Expected 26 Page-2 VFX sprites, got {len(vfx_sprites)}"

    rig = SkeletonRigBuilder()

    # ---- 1. Core Root & Trunk (7 bones) ----
    rig.add_bone_world("root", None, (0.0, 0.0))
    rig.add_bone_px("body_root", "root", (1170.0, 1180.0))
    rig.add_bone_px("hip", "body_root", (1170.0, 1180.0))
    rig.add_bone_px("spine_lower", "hip", (1200.0, 965.0), tip_px=(1235.0, 765.0))
    rig.add_bone_px("chest", "spine_lower", (1235.0, 765.0), tip_px=(1245.0, 595.0))
    rig.add_bone_px("neck", "chest", (1245.0, 595.0), tip_px=(1295.0, 520.0))
    rig.add_bone_px("head", "neck", (1295.0, 520.0), tip_px=(1315.0, 260.0))

    # ---- 2. Both Legs + 2-Bone IK + Foot-Level Transform Constraints (9 bones) ----
    # Exact alpha-overlap calibrated knee centroids (R51-D2 fix: zero knee bump or step!)
    # Far Left Leg: hip(1240,1250) -> neutral-axis knee(1384.0, 1595.0) -> ankle(1415,2005)
    # Far Left Leg: anatomically relocated hip(1192,1245) tucked naturally under skirt -> lush R=50.0 ball-joint knee(1394.0, 1602.0) -> ankle(1415,2005)
    wl_hip = px_to_world(1192.0, 1245.0)
    wl_knee = px_to_world(1394.0, 1602.0)
    wl_ankle = px_to_world(1415.0, 2005.0)
    rig.add_bone_world("leg_l_thigh", "hip", wl_hip, angle_deg(wl_hip, wl_knee), dist2d(wl_hip, wl_knee), wl_knee)
    rig.add_bone_world("leg_l_shin", "leg_l_thigh", wl_knee, angle_deg(wl_knee, wl_ankle), dist2d(wl_knee, wl_ankle), wl_ankle)
    rig.add_bone_world("leg_l_foot", "leg_l_shin", wl_ankle, world_rot_deg=0.0, length=46.0)
    rig.add_bone_world("ik_foot_l", "root", wl_ankle, world_rot_deg=0.0, length=24.0)

    # Near Right Leg: hip(1055,1230) -> compact inscribed-circle ball-joint knee(1056.5, 1622.0, R=52.5) -> ankle(805,2075)
    wr_hip = px_to_world(1055.0, 1230.0)
    wr_knee = px_to_world(1056.5, 1622.0)
    wr_ankle = px_to_world(805.0, 2075.0)
    rig.add_bone_world("leg_r_thigh", "hip", wr_hip, angle_deg(wr_hip, wr_knee), dist2d(wr_hip, wr_knee), wr_knee)
    rig.add_bone_world("leg_r_shin", "leg_r_thigh", wr_knee, angle_deg(wr_knee, wr_ankle), dist2d(wr_knee, wr_ankle), wr_ankle)
    rig.add_bone_world("leg_r_foot", "leg_r_shin", wr_ankle, world_rot_deg=0.0, length=46.0)
    rig.add_bone_px("shoe_r_bow", "leg_r_foot", (745.0, 2045.0), length_world=22.0)
    rig.add_bone_world("ik_foot_r", "root", wr_ankle, world_rot_deg=0.0, length=24.0)

    # ---- 3. Big Fluffy Cat Tail — 5-Bone Chain (5 bones) ----
    rig.add_chain_px(
        ("tail_1", "tail_2", "tail_3", "tail_4", "tail_5"),
        "hip",
        [
            (870.0, 1340.0),
            (754.0, 1466.0),
            (638.0, 1534.0),
            (522.0, 1526.0),
            (406.0, 1373.0),
            (240.0, 1340.0),
        ],
    )

    # ---- 4. Long Back Hair Waterfall — 9-Bone Multi-Strand Tree (9 bones) ----
    rig.add_bone_px("hair_back_root", "head", (1140.0, 480.0), tip_px=(950.0, 540.0))
    rig.add_chain_px(
        ("hair_back_c1", "hair_back_c2", "hair_back_c3", "hair_back_c4"),
        "hair_back_root",
        [
            (950.0, 540.0),
            (875.0, 725.0),
            (815.0, 920.0),
            (735.0, 1125.0),
            (665.0, 1370.0),
        ],
    )
    rig.add_chain_px(
        ("hair_back_u1", "hair_back_u2"),
        "hair_back_c1",
        [
            (770.0, 620.0),
            (540.0, 740.0),
            (370.0, 860.0),
        ],
    )
    rig.add_chain_px(
        ("hair_lower_l1", "hair_lower_l2"),
        "hair_back_c2",
        [
            (470.0, 770.0),
            (430.0, 960.0),
            (355.0, 1175.0),
        ],
    )

    # ---- 5. Coat Tails, Starry Ribbons & Skirt — 15 Bones ----
    rig.add_chain_px(
        ("coat_l_1", "coat_l_2", "coat_l_3"),
        "hip",
        [
            (1055.0, 1060.0),
            (895.0, 1235.0),
            (765.0, 1410.0),
            (645.0, 1615.0),
        ],
    )
    rig.add_chain_px(
        ("coat_r_1", "coat_r_2", "coat_r_3"),
        "hip",
        [
            (1310.0, 1175.0),
            (1365.0, 1345.0),
            (1440.0, 1510.0),
            (1490.0, 1675.0),
        ],
    )
    rig.add_bone_px("coat_tail_r_lining", "coat_r_1", (1250.0, 1250.0), tip_px=(1275.0, 1560.0))
    rig.add_chain_px(
        ("ribbon_l_1", "ribbon_l_2", "ribbon_l_3"),
        "coat_l_2",
        [
            (660.0, 1525.0),
            (606.0, 1665.0),
            (572.0, 1805.0),
            (522.0, 1938.0),
        ],
    )
    rig.add_chain_px(
        ("ribbon_r_1", "ribbon_r_2", "ribbon_r_3"),
        "coat_r_2",
        [
            (1510.0, 1550.0),
            (1528.0, 1680.0),
            (1538.0, 1815.0),
            (1552.0, 1945.0),
        ],
    )
    rig.add_bone_px("skirt_ruffles", "hip", (1170.0, 1135.0), length_world=34.0)
    rig.add_bone_px("skirt_apron", "hip", (1210.0, 1020.0), length_world=42.0)

    # ---- 6. Head Accessories, Cat Ears & Front/Side Locks — 11 Bones ----
    rig.add_bone_px("ear_cat_r", "head", (1235.0, 305.0), tip_px=(1205.0, 155.0))
    rig.add_bone_px("ear_cat_l", "head", (1405.0, 295.0), tip_px=(1465.0, 215.0))
    rig.add_bone_px("ahoge", "head", (1390.0, 285.0), tip_px=(1385.0, 180.0))
    rig.add_bone_px("hair_bun_r", "head", (1170.0, 315.0), length_world=28.0)
    rig.add_bone_px("hairpin_star_l", "head", (1448.0, 325.0), length_world=26.0)
    rig.add_bone_px("earring_star_l", "head", (1376.0, 558.0), tip_px=(1370.0, 620.0))
    rig.add_bone_px("hair_bangs_front", "head", (1345.0, 310.0), length_world=32.0)
    rig.add_chain_px(
        ("hair_side_lock_near_1", "hair_side_lock_near_2"),
        "head",
        [(1195.0, 495.0), (1222.0, 705.0), (1200.0, 915.0)],
    )
    rig.add_chain_px(
        ("hair_side_lock_far_1", "hair_side_lock_far_2"),
        "head",
        [(1375.0, 520.0), (1382.0, 710.0), (1415.0, 895.0)],
    )

    # ---- 7. Pure-Art Live2D Facial Micro-Rig — 7 Bones ----
    # Exact bottom-anchored eye lid pivots matching verify_gate2b_plus.gd!
    erw_bb = parts["eye_r_white"]["canvas_bbox"]
    elw_bb = parts["eye_l_white"]["canvas_bbox"]
    er_anchor_px = (0.5 * (erw_bb[0] + erw_bb[2]), float(erw_bb[3]) - 4.0)
    el_anchor_px = (0.5 * (elw_bb[0] + elw_bb[2]), float(elw_bb[3]) - 3.0)

    rig.add_bone_px("brow_r", "head", tuple(parts["brow_r"]["pivot_xy"]), length_world=14.0)
    rig.add_bone_px("brow_l", "head", tuple(parts["brow_l"]["pivot_xy"]), length_world=10.0)
    rig.add_bone_px("eye_r_lid", "head", er_anchor_px, length_world=14.0)
    rig.add_bone_px("eye_l_lid", "head", el_anchor_px, length_world=12.0)
    rig.add_bone_px("eye_r_iris", "head", tuple(parts["eye_r_iris"]["pivot_xy"]), length_world=10.0)
    rig.add_bone_px("eye_l_iris", "head", tuple(parts["eye_l_iris"]["pivot_xy"]), length_world=8.0)
    rig.add_bone_px("mouth_rig", "head", tuple(parts["mouth_01_smirk_fang"]["pivot_xy"]), length_world=12.0)

    # ---- 8. Both Arms, Swappable Hands, Independent Dual Daggers & Dual-Mount Flask — 10 Bones ----
    # Forensic alpha-overlap calibrated elbow pivots (fixes historical 9px out-of-bounds right elbow bug!):
    #   arm_r_upper & arm_r_forearm_sleeve overlap centroid = (943.2, 695.0)
    #   arm_l_upper & arm_l_forearm_sleeve overlap centroid = (1414.8, 874.8)
    rig.add_bone_px("arm_r_upper", "chest", (1105.0, 650.0), tip_px=(943.2, 695.0))
    rig.add_bone_px("arm_r_forearm", "arm_r_upper", (943.2, 695.0), tip_px=(1016.0, 786.0))
    rig.add_bone_px("hand_r", "arm_r_forearm", (1016.0, 786.0), length_world=28.0)
    rig.add_bone_px("dagger_r", "hand_r", (1020.0, 790.0), tip_px=(560.0, 955.0))

    rig.add_bone_px("arm_l_upper", "chest", (1365.0, 765.0), tip_px=(1414.8, 874.8))
    rig.add_bone_px("arm_l_forearm", "arm_l_upper", (1414.8, 874.8), tip_px=(1585.0, 1085.0))
    rig.add_bone_px("hand_l", "arm_l_forearm", (1585.0, 1085.0), length_world=26.0)
    rig.add_bone_px("dagger_l", "hand_l", (1635.0, 1095.0), tip_px=(1980.0, 845.0))

    # Hip-hanging flask (sways with skirt) + Hand-held flask (exact R45 cradle inside hand_l_grasp_bottle!)
    rig.add_bone_px("potion_flask_hip", "skirt_apron", (1312.0, 1090.0), tip_px=(1320.0, 1185.0))
    # From verify_gate2b_plus.gd lines 389-390: top-left offset (+54, -54) from hand_l(1585,1085), flask size (103x130)
    # Center of flask in hand_l space = (1585 + 54 + 51.5, 1085 - 54 + 65.0) = (1690.5, 1096.0)
    rig.add_bone_px("potion_flask_hand", "hand_l", (1690.5, 1096.0), length_world=24.0)

    # ---- 9. 2 Independent Floating 3D Star Orbs + 7 Built-In Cel Combat VFX — 9 Bones ----
    rig.add_bone_px("star_orb_left", "root", (352.0, 496.0), length_world=34.0)
    rig.add_bone_px("star_orb_right", "root", (1852.0, 270.0), length_world=28.0)

    rig.add_bone_px("vfx_ground_shadow", "root", (1100.0, 2169.0), length_world=40.0)
    rig.add_bone_px("vfx_slash_cyan", "body_root", (1440.0, 950.0), length_world=40.0)
    rig.add_bone_px("vfx_slash_violet", "body_root", (1440.0, 1010.0), length_world=40.0)
    rig.add_bone_px("vfx_dagger_proj", "body_root", (1480.0, 880.0), length_world=40.0)
    rig.add_bone_px("vfx_star_burst", "root", (1170.0, 1180.0), length_world=40.0)
    rig.add_bone_px("vfx_poison_swirl", "body_root", (1520.0, 1020.0), length_world=40.0)
    rig.add_bone_px("vfx_shield_ward", "body_root", (1470.0, 1020.0), length_world=40.0)

    # ---- 10. GA-1 Clean Dual-Layer Page-2 Prismatic VFX Array — 28 Bones (6 back + 22 front) ----
    # Parented directly to `root` so card_backflip +360 deg body_root rotation NEVER spins arena VFX/cards!
    vfx_anchor_world = rig.world_pos["body_root"]
    for sname, _blend, _atts in PAGE2_BACK_SLOTS + PAGE2_FRONT_SLOTS:
        rig.add_bone_world(sname, "root", vfx_anchor_world, world_rot_deg=0.0, length=36.0)

    assert len(rig.bones_json) == 110, f"Expected 110 total bones (82 char + 28 GA-1 VFX), got {len(rig.bones_json)}"

    # =========================================================================
    # Exact Draw Order Slots (100% R47/R50 Verified Z-Order + Dual-Layer Page-2 VFX!)
    # =========================================================================
    slots_spec: List[Tuple[str, str, Optional[str], str]] = [
        # (slot_name, bone_name, default_attachment, blend)
        ("vfx_ground_shadow",       "vfx_ground_shadow",     None,                        "normal"),
        ("star_orb_right",          "star_orb_right",        "star_orb_right",            "normal"),
        # Back-layer Page-2 VFX slots (strictly BEHIND hair_back_lower_l & hair_back_main!)
        *[(sn, sn, None, bl) for sn, bl, _ in PAGE2_BACK_SLOTS],
        ("hair_back_lower_l",       "hair_lower_l1",         "hair_back_lower_l",         "normal"),
        ("hair_back_main",          "hair_back_root",        "hair_back_main",            "normal"),
        ("tail_cat_full",           "tail_1",                "tail_cat_full",             "normal"),
        ("ribbon_starry_l",         "ribbon_l_1",            "ribbon_starry_l",           "normal"),
        ("ribbon_starry_r",         "ribbon_r_1",            "ribbon_starry_r",           "normal"),
        ("coat_tail_r_lining_back", "coat_tail_r_lining",    "coat_tail_r_lining_back",   "normal"),
        # Left arm (far): potion_flask_hand behind hand_l_swap (curled fingers over bottle!), both tucked behind sleeve cuff!
        ("arm_l_upper",             "arm_l_upper",           "arm_l_upper",               "normal"),
        ("potion_flask_hand",       "potion_flask_hand",     None,                        "normal"),
        ("hand_l_swap",             "hand_l",                None,                        "normal"),
        ("arm_l_forearm_sleeve",    "arm_l_forearm",         "arm_l_forearm_sleeve",      "normal"),
        ("hand_l_back",             "hand_l",                "hand_l_back",               "normal"),
        ("dagger_l",                "dagger_l",              "dagger_l",                  "normal"),
        ("hand_l_fingers_front",    "hand_l",                "hand_l_fingers_front",      "normal"),
        # Far Left Leg
        ("foot_l_shoe",             "leg_l_foot",            "foot_l_shoe",               "normal"),
        ("leg_l_shin_sock",         "leg_l_shin",            "leg_l_shin_sock",           "normal"),
        ("leg_l_thigh",             "leg_l_thigh",           "leg_l_thigh",               "normal"),
        # Near Right Leg
        ("shoe_r_bow",              "shoe_r_bow",            "shoe_r_bow",                "normal"),
        ("foot_r_shoe",             "leg_r_foot",            "foot_r_shoe",               "normal"),
        ("leg_r_shin_sock",         "leg_r_shin",            "leg_r_shin_sock",           "normal"),
        ("leg_r_thigh",             "leg_r_thigh",           "leg_r_thigh",               "normal"),
        # Pelvis, Coat Tails, Waist, Apron, Hip Flask
        ("pelvis_skirt_ruffle",     "skirt_ruffles",         "pelvis_skirt_ruffle",       "normal"),
        ("coat_tail_r_far",         "coat_r_1",              "coat_tail_r_far",           "normal"),
        ("coat_tail_l_near",        "coat_l_1",              "coat_tail_l_near",          "normal"),
        ("torso_waist_belt",        "spine_lower",           "torso_waist_belt",          "normal"),
        ("skirt_front_apron",       "skirt_apron",           "skirt_front_apron",         "normal"),
        ("potion_flask_nebula",     "potion_flask_hip",      "potion_flask_nebula",       "normal"),
        # Neck & Chest
        ("neck",                    "neck",                  "neck",                      "normal"),
        ("torso_chest_bodice",      "chest",                 "torso_chest_bodice",        "normal"),
        # Head base + Ears + Bun
        ("hair_bun_r",              "hair_bun_r",            "hair_bun_r",                "normal"),
        ("ear_cat_l",               "ear_cat_l",             "ear_cat_l",                 "normal"),
        ("ear_cat_r",               "ear_cat_r",             "ear_cat_r",                 "normal"),
        ("head_face_base",          "head",                  "head_face_base",            "normal"),
        # System 2: Native Gemini Full-Face Expressions (z=32, strictly under hair_bangs_front!)
        # Default = expr_01_default_predator for 100.00% Rest-Pose parity against Gate #2A Master!
        ("face_native_expr",        "head",                  "expr_01_default_predator",  "normal"),
        ("hair_bangs_front",        "hair_bangs_front",      "hair_bangs_front",          "normal"),
        # System 1: Pure-Art Live2D Eye-Tracking Micro-Rig (z=34, strictly matching verify_gate2b_plus.gd!)
        ("face_micro_base",         "head",                  None,                        "normal"),
        ("eye_r_white",             "eye_r_lid",             None,                        "normal"),
        ("eye_r_clip",              "eye_r_lid",             None,                        "normal"),
        ("eye_r_iris",              "eye_r_iris",            None,                        "normal"),
        ("eye_r_lash_open",         "eye_r_lid",             None,                        "normal"),
        ("eye_r_lid_closed",        "head",                  None,                        "normal"),
        ("eye_l_white",             "eye_l_lid",             None,                        "normal"),
        ("eye_l_clip",              "eye_l_lid",             None,                        "normal"),
        ("eye_l_iris",              "eye_l_iris",            None,                        "normal"),
        ("eye_l_lash_open",         "eye_l_lid",             None,                        "normal"),
        ("eye_l_lid_closed",        "head",                  None,                        "normal"),
        ("mouth_rig",               "mouth_rig",             None,                        "normal"),
        ("brow_r",                  "brow_r",                None,                        "normal"),
        ("brow_l",                  "brow_l",                None,                        "normal"),
        # Front head ornaments & side hair locks
        ("hairpin_star_l",          "hairpin_star_l",        "hairpin_star_l",            "normal"),
        ("ahoge",                   "ahoge",                 "ahoge",                     "normal"),
        ("earring_star_l",          "earring_star_l",        "earring_star_l",            "normal"),
        ("hair_side_lock_far",      "hair_side_lock_far_1",  "hair_side_lock_far",        "normal"),
        ("hair_side_lock_near",     "hair_side_lock_near_1", "hair_side_lock_near",       "normal"),
        # Right arm (near): hand_r_swap sits BEFORE arm_r_forearm_sleeve so cuff cleanly covers wrist!
        ("arm_r_upper",             "arm_r_upper",           "arm_r_upper",               "normal"),
        ("hand_r_swap",             "hand_r",                None,                        "normal"),
        ("arm_r_forearm_sleeve",    "arm_r_forearm",         "arm_r_forearm_sleeve",      "normal"),
        ("hand_r_back",             "hand_r",                "hand_r_back",               "normal"),
        ("dagger_r",                "dagger_r",              "dagger_r",                  "normal"),
        ("hand_r_fingers_front",    "hand_r",                "hand_r_fingers_front",      "normal"),
        ("star_orb_left",           "star_orb_left",         "star_orb_left",             "normal"),
        # Foreground Cel Combat VFX (additive blend bypasses normal_material rim shader & glows cleanly!)
        ("vfx_poison_swirl",        "vfx_poison_swirl",      None,                        "additive"),
        ("vfx_shield_ward",         "vfx_shield_ward",       None,                        "additive"),
        ("vfx_slash_violet",        "vfx_slash_violet",      None,                        "additive"),
        ("vfx_slash_cyan",          "vfx_slash_cyan",        None,                        "additive"),
        ("vfx_dagger_proj",         "vfx_dagger_proj",       None,                        "normal"),
        ("vfx_star_burst",          "vfx_star_burst",        None,                        "additive"),
        # Front-layer Page-2 Prismatic VFX slots (additive glow + normal props bypassing Page-1 normal shader!)
        *[(sn, sn, None, bl) for sn, bl, _ in PAGE2_FRONT_SLOTS],
    ]

    slots_json = []
    for sname, bname, att_name, blend in slots_spec:
        sd: dict = {"name": sname, "bone": bname}
        if att_name is not None:
            sd["attachment"] = att_name
        if blend != "normal":
            sd["blend"] = blend
        slots_json.append(sd)

    # =========================================================================
    # Build Skin Attachments (21 Zero-Gap Weighted Meshes + 2 Eye Clip Masks + Regions)
    # =========================================================================
    attachments: Dict[str, Dict[str, dict]] = {}

    # 6 classic flowing soft meshes (hair_back_main & both side locks upgraded below to head-locked!)
    mesh_specs = {
        "tail_cat_full":       (("tail_1", "tail_2", "tail_3", "tail_4", "tail_5"), 12, 8, 0.72),
        "hair_back_lower_l":   (("hair_back_u2", "hair_lower_l1", "hair_lower_l2"), 6, 10, 0.78),
        "coat_tail_l_near":    (("coat_l_1", "coat_l_2", "coat_l_3"), 8, 10, 0.75),
        "coat_tail_r_far":     (("coat_r_1", "coat_r_2", "coat_r_3"), 10, 18, 0.75),
        "ribbon_starry_l":     (("ribbon_l_1", "ribbon_l_2", "ribbon_l_3"), 5, 10, 0.72),
        "ribbon_starry_r":     (("ribbon_r_1", "ribbon_r_2", "ribbon_r_3"), 5, 10, 0.72),
    }
    def _coat_r_far_left_edge(py: float) -> float:
        # Smooth laser-straight left mesh boundary hugging the real lilac coat edge (0 sawtooth, 0 stray whisker, 0 PNG edit!)
        if py <= 1435.0:
            return 1204.0
        # Real lilac coat edge runs linearly from (1315,1450) -> (1393,1615); keep 3px outer margin for crisp dark border!
        x_diag = 1309.0 + (min(py, 1630.0) - 1450.0) * 0.472
        if py < 1455.0:
            t = (py - 1435.0) / 20.0
            return 1204.0 * (1.0 - t) + x_diag * t
        return x_diag

    mesh_stats = {"count": 0, "verts": 0, "tris": 0}
    for pname, (mbones, nx, ny, sig) in mesh_specs.items():
        lcf = _coat_r_far_left_edge if pname == "coat_tail_r_far" else None
        matt, vc, tc = build_weighted_mesh_attachment(rig, parts[pname], mbones, nx, ny, sig, left_clip_x_fn=lcf)
        attachments[pname] = {pname: matt}
        mesh_stats["count"] += 1
        mesh_stats["verts"] += vc
        mesh_stats["tris"] += tc

    # 1. Crown-Locked `hair_back_main` + Head-Locked Front Side Locks (ZERO cheek cut block, ZERO ear/jaw vertical slits!)
    hmatt, vc, tc = build_crown_locked_hair_mesh(
        rig, parts["hair_back_main"],
        ("hair_back_root", "hair_back_c1", "hair_back_c2", "hair_back_c3", "hair_back_c4", "hair_back_u1", "hair_back_u2"),
        nx=14, ny=14, sigma_scale=0.78,
    )
    attachments["hair_back_main"] = {"hair_back_main": hmatt}
    mesh_stats["count"] += 1; mesh_stats["verts"] += vc; mesh_stats["tris"] += tc

    for sl_name, sl_bones, ly_px, by_px in [
        ("hair_side_lock_near", ("hair_side_lock_near_1", "hair_side_lock_near_2"), 640.0, 745.0),
        ("hair_side_lock_far",  ("hair_side_lock_far_1",  "hair_side_lock_far_2"),  620.0, 715.0),
    ]:
        slm, vc, tc = build_head_locked_sidelock_mesh(rig, parts[sl_name], sl_bones, ly_px, by_px, nx=6, ny=12)
        attachments[sl_name] = {sl_name: slm}
        mesh_stats["count"] += 1; mesh_stats["verts"] += vc; mesh_stats["tris"] += tc

    # 2. Deep-Socket Rigid Cat Ears (ZERO root scissor-shear! Intact ear belly & white fluff rotate smoothly
    #    around deep skull-buried socket pivots behind head_face_base/hair_bangs_front via direct_region_parts below!)

    # 3. Clean Spherical-Shoulder Upper Arm (`arm_r_upper` rigid region -> 0 bare-shoulder bulge & 0 folded tris!)
    #    + Smooth 2-Bone-Elbow Sleeve Meshes (`arm_upper <-> arm_forearm`, cuffs 100% rigid!)
    arm_mesh_specs = [
        # Right Forearm Sleeve: smooth 22px elbow transition so white lace cuff (y>=717) is 100% rigid on arm_r_forearm!
        ("arm_r_forearm_sleeve", "arm_r_upper", "arm_r_forearm", (943.2, 695.0),  (0.14, 0.99),  22.0, False, (0.0, 0.0), (1.0, 0.0), 34.0, 8, 10),
        # Left Arm: clean spherical shoulder + smooth 36px elbow sleeve transition (ZERO inverted shoulder tris!)
        ("arm_l_upper",          "arm_l_upper", "arm_l_forearm", (1414.8, 874.8), (0.52, 0.854), 36.0, False, (0.0, 0.0), (1.0, 0.0), 36.0, 8, 8),
        ("arm_l_forearm_sleeve", "arm_l_upper", "arm_l_forearm", (1414.8, 874.8), (0.52, 0.854), 36.0, False, (0.0, 0.0), (1.0, 0.0), 36.0, 8, 10),
    ]
    for apname, ub, fb, epx, eaxis, eband, inc_sh, spx, saxis, sband, anx, any_ in arm_mesh_specs:
        amatt, vc, tc = build_arm_sleeve_mesh(
            rig, parts[apname], ub, fb, epx, eaxis, eband,
            include_shoulder=inc_sh, shoulder_px=spx, shoulder_axis_px=saxis, shoulder_band_px=sband,
            nx=anx, ny=any_,
        )
        attachments[apname] = {apname: amatt}
        mesh_stats["count"] += 1; mesh_stats["verts"] += vc; mesh_stats["tris"] += tc

    # 4. 100% Volume-Preserving Inscribed-Circle Ball-Joint Knees + 4 Smooth 2-Bone Ankle Meshes!
    #    - leg_l_thigh & leg_r_thigh: 100% rigid volume-preserving ball-joint rotation (via direct_region_parts below -> ZERO LBS cos(dTheta/2) collapse!)
    #    - leg_l_shin_sock & leg_r_shin_sock: 100% rigid across knee & calf, smoothly 2-bone blended ONLY across +-18px ankle cuff (`leg_shin <-> leg_foot`)!
    #    - foot_l_shoe & foot_r_shoe: shared exact 2-bone ankle blend (`leg_shin <-> leg_foot`) -> ZERO ankle crack even at -48 deg!
    for spname, fpname, sb, fb, kw, aw, aov_px in [
        ("leg_l_shin_sock", "foot_l_shoe", "leg_l_shin", "leg_l_foot", wl_knee, wl_ankle, (1401.2, 1989.2)),
        ("leg_r_shin_sock", "foot_r_shoe", "leg_r_shin", "leg_r_foot", wr_knee, wr_ankle, (800.7, 2066.2)),
    ]:
        smatt, vc, tc = build_ankle_shoe_mesh(
            rig, parts[spname], sb, fb, kw, aw, aov_px, ankle_band_px=18.0, nx=8, ny=16,
        )
        attachments[spname] = {spname: smatt}
        mesh_stats["count"] += 1; mesh_stats["verts"] += vc; mesh_stats["tris"] += tc

        fmatt, fvc, ftc = build_ankle_shoe_mesh(
            rig, parts[fpname], sb, fb, kw, aw, aov_px, ankle_band_px=18.0, nx=6, ny=8,
        )
        attachments[fpname] = {fpname: fmatt}
        mesh_stats["count"] += 1; mesh_stats["verts"] += fvc; mesh_stats["tris"] += ftc

    # Standard 1:1 region attachments (rest-pose exact!)
    slot_to_bone = {s: b for s, b, _, _ in slots_spec}
    direct_region_parts = [
        "star_orb_right", "star_orb_left",
        "coat_tail_r_lining_back",
        "hand_l_back", "dagger_l", "hand_l_fingers_front",
        "leg_l_thigh", "leg_r_thigh",
        "shoe_r_bow",
        "pelvis_skirt_ruffle", "torso_waist_belt", "skirt_front_apron", "potion_flask_nebula",
        "neck", "torso_chest_bodice",
        "hair_bun_r", "ear_cat_r", "ear_cat_l", "head_face_base", "hair_bangs_front",
        "hairpin_star_l", "ahoge", "earring_star_l",
        "arm_r_upper", "hand_r_back", "dagger_r", "hand_r_fingers_front",
        # System 1 micro-rig direct regions
        "face_micro_base",
        "eye_r_white", "eye_r_iris", "eye_r_lash_open", "eye_r_lid_closed",
        "eye_l_white", "eye_l_iris", "eye_l_lash_open", "eye_l_lid_closed",
        "brow_r", "brow_l",
    ]
    for pname in direct_region_parts:
        attachments[pname] = {pname: rig.region_attachment(parts[pname], slot_to_bone[pname])}

    # Eye clipping masks (exact convex hulls of sclera alpha!)
    attachments["eye_r_clip"] = {
        "eye_r_clip": build_eye_clipping_attachment(rig, parts["eye_r_white"], "eye_r_lid", "eye_r_iris")
    }
    attachments["eye_l_clip"] = {
        "eye_l_clip": build_eye_clipping_attachment(rig, parts["eye_l_white"], "eye_l_lid", "eye_l_iris")
    }

    # System 2 Native Full-Face Expressions (all 6 inside face_native_expr slot!)
    attachments["face_native_expr"] = {}
    for ename in (
        "expr_01_default_predator",
        "expr_02_blink",
        "expr_03_attack_fierce",
        "expr_04_cast_smug",
        "expr_05_hurt_wince",
        "expr_06_low_hp_defiant",
    ):
        attachments["face_native_expr"][ename] = rig.region_attachment(parts[ename], "head")

    # System 1 Pure-Art Mouths (ONLY native smirk_fang & grin_fierce — ZERO PIL hand-drawn mouths!)
    attachments["mouth_rig"] = {
        "mouth_01_smirk_fang": rig.region_attachment(parts["mouth_01_smirk_fang"], "mouth_rig"),
        "mouth_02_grin_fierce": rig.region_attachment(parts["mouth_02_grin_fierce"], "mouth_rig"),
    }

    # Swappable Hands (3 right + 3 left tucked dead-center inside wide white-lace sleeve cuffs!)
    # Calibrated pixel offsets for hand_r_swap align wrist squarely into heart of arm_r_forearm_sleeve ruffle (ZERO PNG change!)
    hand_r_cuff_off = {
        "hand_r_point":        (-20.0, 28.0),
        "hand_r_open_palm":    (-20.0, 30.0),
        "hand_r_grasp_bottle": (-18.0, 24.0),
    }
    attachments["hand_r_swap"] = {}
    for hname, (odx_px, ody_px) in hand_r_cuff_off.items():
        att = rig.region_attachment(parts[hname], "hand_r")
        # Shift in Spine +Y-up world -> hand_r has 0 deg rest rot, so local x += odx*S, local y -= ody*S!
        att["x"] = round(float(att["x"]) + odx_px * S_WORLD, 3)
        att["y"] = round(float(att["y"]) - ody_px * S_WORLD, 3)
        attachments["hand_r_swap"][hname] = att
    attachments["hand_l_swap"] = {
        hname: rig.region_attachment(parts[hname], "hand_l")
        for hname in ("hand_l_open_palm", "hand_l_point", "hand_l_grasp_bottle")
    }

    # Hand-held Nebula Potion Flask (centered on potion_flask_hand, tilted +10 deg in Spine +Y-up = -10 deg in Godot Y-down!)
    p_flask = parts["potion_flask_nebula"]
    attachments["potion_flask_hand"] = {
        "potion_flask_nebula": rig.region_attachment(
            p_flask,
            "potion_flask_hand",
            override_world_center=rig.world_pos["potion_flask_hand"],
            override_rot_deg=10.0,
        )
    }

    # 7 Built-In Cel Combat VFX Attachments (centered cleanly on their VFX bones!)
    attachments["vfx_ground_shadow"] = {
        "vfx_ground_shadow": rig.region_attachment(parts["vfx_ground_shadow"], "vfx_ground_shadow")
    }
    vfx_centered = [
        ("vfx_slash_cyan",   "vfx_slash_arc_cyan",    1.05),
        ("vfx_slash_violet", "vfx_slash_arc_violet",  1.05),
        ("vfx_dagger_proj",  "vfx_dagger_projectile", 0.92),
        ("vfx_star_burst",   "vfx_star_burst_4pt",    0.95),
        ("vfx_poison_swirl", "vfx_poison_swirl",      1.05),
        ("vfx_shield_ward",  "vfx_shield_ward",       1.08),
    ]
    for sname, pname, smult in vfx_centered:
        bname = slot_to_bone[sname]
        attachments[sname] = {
            pname: rig.region_attachment(
                parts[pname], bname, override_world_center=rig.world_pos[bname], scale_mult=smult
            )
        }

    # Dual-Layer Page-2 Prismatic VFX Attachments (calibrated world sizes + exact pivot_norm offsets, 26/26 NATIVE!)
    for sname, _blend, att_names in PAGE2_BACK_SLOTS + PAGE2_FRONT_SLOTS:
        slot_atts: Dict[str, dict] = {}
        for aname in att_names:
            assert aname in vfx_sprites, f"Missing native Page-2 sprite in vfx_manifest.json: {aname}"
            sp = vfx_sprites[aname]
            sw, sh = sp["size_wh"]
            px, py = sp["pivot_norm"]
            sc = PAGE2_VFX_WORLD_SCALE[aname]
            ww = sw * sc
            wh = sh * sc
            ox = (0.5 - px) * ww
            oy = (py - 0.5) * wh
            slot_atts[aname] = {
                "x": round(ox, 3),
                "y": round(oy, 3),
                "width": round(ww, 3),
                "height": round(wh, 3),
            }
        attachments[sname] = slot_atts

    # =========================================================================
    # 2-Bone IK Constraints (Both Legs) + Foot-Level Transform Constraints
    # =========================================================================
    ik_constraints = [
        {
            "name": "ik_leg_l",
            "order": 0,
            "bones": ["leg_l_thigh", "leg_l_shin"],
            "target": "ik_foot_l",
            "bendPositive": False,  # Verified: knees bend naturally forward (+X)!
        },
        {
            "name": "ik_leg_r",
            "order": 1,
            "bones": ["leg_r_thigh", "leg_r_shin"],
            "target": "ik_foot_r",
            "bendPositive": False,  # Verified: knees bend naturally forward (+X)!
        },
    ]

    transform_constraints = [
        {
            "name": "tf_foot_l_level",
            "order": 2,
            "bones": ["leg_l_foot"],
            "target": "ik_foot_l",
            "mixRotate": 1.0,
            "mixX": 0.0,
            "mixY": 0.0,
            "mixScaleX": 0.0,
            "mixScaleY": 0.0,
            "mixShearY": 0.0,
        },
        {
            "name": "tf_foot_r_level",
            "order": 3,
            "bones": ["leg_r_foot"],
            "target": "ik_foot_r",
            "mixRotate": 1.0,
            "mixX": 0.0,
            "mixY": 0.0,
            "mixScaleX": 0.0,
            "mixScaleY": 0.0,
            "mixShearY": 0.0,
        },
    ]

    events_json = {ev: {} for ev in ALL_SPINE_EVENTS}
    animations_json = build_all_animations()

    skel_json = {
        "skeleton": {
            "hash": "GeminiSilent_Hakimi_Gate2C_v2",
            "spine": "4.2.43",
            "x": -390.0,
            "y": -20.0,
            "width": 780.0,
            "height": TARGET_SPINE_HEIGHT,
            "images": "./",
        },
        "bones": rig.bones_json,
        "slots": slots_json,
        "ik": ik_constraints,
        "transform": transform_constraints,
        "skins": [
            {
                "name": "default",
                "attachments": attachments,
            }
        ],
        "events": events_json,
        "animations": animations_json,
    }

    audit_summary = run_rig_and_choreography_audit(rig, skel_json)

    return {
        "manifest": manifest,
        "vfx_manifest": vfx_manifest,
        "skel_json": skel_json,
        "mesh_stats": mesh_stats,
        "audit": audit_summary,
    }


# =============================================================================
# 6. Automated FK Blade Orientation, 2-Bone IK Reach & Dual-Face Self-Audit
# =============================================================================

def _sample_scalar_timeline(keys: Sequence[dict], t: float, field: str = "value", default: float = 0.0) -> float:
    if not keys:
        return default
    if t <= keys[0]["time"]:
        return float(keys[0].get(field, default))
    if t >= keys[-1]["time"]:
        return float(keys[-1].get(field, default))
    for i in range(len(keys) - 1):
        t0, t1 = float(keys[i]["time"]), float(keys[i + 1]["time"])
        if t0 <= t <= t1:
            v0 = float(keys[i].get(field, default))
            if keys[i].get("curve") == "stepped" or t1 <= t0:
                return v0
            v1 = float(keys[i + 1].get(field, default))
            u = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * u
    return float(keys[-1].get(field, default))


def _sample_vec2_timeline(keys: Sequence[dict], t: float) -> Tuple[float, float]:
    if not keys:
        return (0.0, 0.0)
    if t <= keys[0]["time"]:
        return (float(keys[0].get("x", 0.0)), float(keys[0].get("y", 0.0)))
    if t >= keys[-1]["time"]:
        return (float(keys[-1].get("x", 0.0)), float(keys[-1].get("y", 0.0)))
    for i in range(len(keys) - 1):
        t0, t1 = float(keys[i]["time"]), float(keys[i + 1]["time"])
        if t0 <= t <= t1:
            x0, y0 = float(keys[i].get("x", 0.0)), float(keys[i].get("y", 0.0))
            if keys[i].get("curve") == "stepped" or t1 <= t0:
                return (x0, y0)
            x1, y1 = float(keys[i + 1].get("x", 0.0)), float(keys[i + 1].get("y", 0.0))
            u = (t - t0) / (t1 - t0)
            return (x0 + (x1 - x0) * u, y0 + (y1 - y0) * u)
    return (float(keys[-1].get("x", 0.0)), float(keys[-1].get("y", 0.0)))


def _eval_fk_world(skel_json: dict, anim: dict, t: float) -> Tuple[Dict[str, Tuple[float, float]], Dict[str, float]]:
    """Evaluate exact Spine world position & world rotation (deg) for every bone at time t."""
    abones = anim.get("bones", {})
    wpos: Dict[str, Tuple[float, float]] = {}
    wrot: Dict[str, float] = {}
    for b in skel_json["bones"]:
        name = b["name"]
        parent = b.get("parent")
        bx = float(b.get("x", 0.0))
        by = float(b.get("y", 0.0))
        brot = float(b.get("rotation", 0.0))

        bt = abones.get(name, {})
        dx, dy = _sample_vec2_timeline(bt.get("translate", []), t)
        drot = _sample_scalar_timeline(bt.get("rotate", []), t, "value", 0.0)
        lx, ly, lrot = bx + dx, by + dy, brot + drot

        if parent is None:
            wpos[name] = (lx, ly)
            wrot[name] = lrot
        else:
            px, py = wpos[parent]
            pr = wrot[parent]
            rx, ry = _rot2d(lx, ly, pr)
            wpos[name] = (px + rx, py + ry)
            wrot[name] = pr + lrot
    return wpos, wrot


def run_rig_and_choreography_audit(rig: SkeletonRigBuilder, skel_json: dict) -> dict:
    """Hard-assert FK outward blade orientation, 2-Bone IK reachability, dual-face isolation, backflip +360, & die hair drape."""
    anims = skel_json["animations"]
    assert len(anims) == 17, f"Expected 17 animations, got {len(anims)}"

    # 1. Rest Pose cleanliness: all VFX slots must have attachment == None
    vfx_slot_names = [s["name"] for s in skel_json["slots"] if s["name"].startswith("vfx_")]
    for s in skel_json["slots"]:
        if s["name"].startswith("vfx_"):
            assert "attachment" not in s, f"VFX slot {s['name']} must be hidden in Rest Pose!"

    # 2. Dual-system face mutual exclusion across EVERY keyframe of EVERY animation
    for aname, adata in anims.items():
        aslots = adata.get("slots", {})
        all_times = sorted({
            float(k["time"])
            for sn in ("face_native_expr",) + MICRO_SLOTS
            for k in aslots.get(sn, {}).get("attachment", [])
        })
        if not all_times:
            all_times = [0.0]

        def _att_at(sn: str, t_q: float) -> Optional[str]:
            keys = aslots.get(sn, {}).get("attachment", [])
            cur = "expr_01_default_predator" if sn == "face_native_expr" else None
            for k in keys:
                if float(k["time"]) <= t_q + 1e-6:
                    cur = k["name"]
            return cur

        for t_q in all_times:
            nat = _att_at("face_native_expr", t_q)
            mic = any(_att_at(ms, t_q) is not None for ms in MICRO_SLOTS)
            assert not (nat is not None and mic), f"Dual-face overlap in {aname} at t={t_q}!"

    # 2b. Gate A Anatomical Safety Envelopes across ALL 17 animations (ZERO sleeve/ear tearing!)
    safety_envelopes = {
        "arm_r_upper":   (-28.0, 30.0),
        "arm_r_forearm": (-45.0, 45.0),
        "arm_l_upper":   (-65.0, 95.0),
        "arm_l_forearm": (-55.0, 55.0),
        "ear_cat_r":     (-18.0, 24.0),
        "ear_cat_l":     (-24.0, 18.0),
    }
    for aname, adata in anims.items():
        abones = adata.get("bones", {})
        for bn, (lo, hi) in safety_envelopes.items():
            for k in abones.get(bn, {}).get("rotate", []):
                val = float(k.get("value", 0.0))
                assert lo - 0.1 <= val <= hi + 0.1, (
                    f"ANATOMICAL ENVELOPE VIOLATION in {aname}@{k['time']}s {bn}={val:.1f} outside [{lo},{hi}]!"
                )

    # 3. FK Outward Blade Orientation Audit (ZERO self-pointing blades!)
    theta0_r = angle_deg(rig.world_pos["dagger_r"], rig.bone_tip_world["dagger_r"])  # -160.27 deg
    len_r = dist2d(rig.world_pos["dagger_r"], rig.bone_tip_world["dagger_r"])
    theta0_l = angle_deg(rig.world_pos["dagger_l"], rig.bone_tip_world["dagger_l"])  # +35.93 deg
    len_l = dist2d(rig.world_pos["dagger_l"], rig.bone_tip_world["dagger_l"])

    blade_checks = [
        ("attack",             0.26, ["dagger_r", "dagger_l"]),
        ("attack",             0.38, ["dagger_r", "dagger_l"]),
        ("card_strike",        0.25, ["dagger_r", "dagger_l"]),
        ("card_strike",        0.38, ["dagger_r", "dagger_l"]),
        ("card_neutralize",    0.23, ["dagger_l"]),
        ("card_deadly_poison", 0.42, ["dagger_r"]),
        ("card_deadly_poison", 0.64, ["dagger_r"]),
        ("card_shiv",          0.22, ["dagger_r"]),
    ]
    blade_report: List[str] = []
    for aname, t_q, active_blades in blade_checks:
        wpos, wrot = _eval_fk_world(skel_json, anims[aname], t_q)
        for bn in active_blades:
            t0 = theta0_r if bn == "dagger_r" else theta0_l
            blen = len_r if bn == "dagger_r" else len_l
            tip_ang = wrap_deg(t0 + wrot[bn])
            dx = blen * math.cos(math.radians(tip_ang))
            assert -45.0 <= tip_ang <= 45.0 and dx > 135.0, (
                f"BLADE SELF-POINT VIOLATION in {aname}@{t_q}s {bn}: tip_ang={tip_ang:.1f} deg, dx={dx:.1f}!"
            )
            blade_report.append(f"{aname}@{t_q:.2f}s {bn}={tip_ang:+.1f}deg (dx={dx:+.1f})")

    # Verify Gate A STS2 Mechanics Exact Counts:
    #  - card_shiv: EXACTLY 1 launched blade (vfx_blade_01) pointing +0 deg +X
    shiv_slots = anims["card_shiv"].get("slots", {})
    shiv_blades = [sn for sn in shiv_slots if sn.startswith("vfx_blade_") and any(k["name"] for k in shiv_slots[sn].get("attachment", []))]
    assert shiv_blades == ["vfx_blade_01"], f"card_shiv must launch EXACTLY 1 blade, got {shiv_blades}!"
    _, wrot_sh = _eval_fk_world(skel_json, anims["card_shiv"], 0.28)
    assert abs(wrap_deg(wrot_sh["vfx_blade_01"])) <= 10.0, "card_shiv single blade must fly horizontally +X!"
    wp_sh22, _ = _eval_fk_world(skel_json, anims["card_shiv"], 0.22)
    throw_gap = dist2d(wp_sh22["hand_l"], wp_sh22["vfx_blade_01"])
    assert wp_sh22["hand_l"][0] >= 280.0 and throw_gap <= 195.0, (
        f"card_shiv@0.22s throwing hand_l={wp_sh22['hand_l']} disconnected from vfx_blade_01={wp_sh22['vfx_blade_01']} (d={throw_gap:.1f})!"
    )

    #  - card_blade_dance: EXACTLY 4 FOREGROUND orbiting/hovering blades (vfx_blade_01..04 ABOVE tail & hair, NEVER fired >450u right!)
    bd_slots = anims["card_blade_dance"].get("slots", {})
    bd_blades = sorted(sn for sn in bd_slots if sn.startswith("vfx_blade_") and any(k["name"] for k in bd_slots[sn].get("attachment", [])))
    assert bd_blades == ["vfx_blade_01", "vfx_blade_02", "vfx_blade_03", "vfx_blade_04"], (
        f"card_blade_dance must summon EXACTLY 4 FOREGROUND blades (above tail!), got {bd_blades}!"
    )
    wp_bd_end, _ = _eval_fk_world(skel_json, anims["card_blade_dance"], 0.72)
    for bsn in bd_blades:
        assert wp_bd_end[bsn][0] < 430.0, f"card_blade_dance {bsn} fired too far right ({wp_bd_end[bsn][0]:.1f}); must orbit & hover!"

    #  - card_survivor: EXACTLY 1 discard card (vfx_card_01)
    surv_cards = [sn for sn in anims["card_survivor"].get("slots", {}) if sn.startswith("vfx_card_") and any(k["name"] for k in anims["card_survivor"]["slots"][sn].get("attachment", []))]
    assert surv_cards == ["vfx_card_01"], f"card_survivor must discard EXACTLY 1 card, got {surv_cards}!"

    #  - card_acrobatics: EXACTLY 3 draw + 1 discard = 4 card slots
    acro_cards = sorted(sn for sn in anims["card_acrobatics"].get("slots", {}) if sn.startswith("vfx_card_") and any(k["name"] for k in anims["card_acrobatics"]["slots"][sn].get("attachment", [])))
    assert acro_cards == ["vfx_card_01", "vfx_card_02", "vfx_card_04", "vfx_card_back_01"], (
        f"card_acrobatics must animate exact Draw 3 + Discard 1, got {acro_cards}!"
    )

    #  - card_backflip: EXACTLY 2 draw cards
    bf_cards = sorted(sn for sn in anims["card_backflip"].get("slots", {}) if sn.startswith("vfx_card_") and any(k["name"] for k in anims["card_backflip"]["slots"][sn].get("attachment", [])))
    assert bf_cards == ["vfx_card_01", "vfx_card_02"], f"card_backflip must draw EXACTLY 2 cards, got {bf_cards}!"

    # 4. 2-Bone IK Reachability Audit (GA-2: <= 97.8% across dense 0.02s sampling whenever IK mix > 0.5!)
    max_l = rig.bone_len["leg_l_thigh"] + rig.bone_len["leg_l_shin"]
    max_r = rig.bone_len["leg_r_thigh"] + rig.bone_len["leg_r_shin"]
    worst_ik_pct = 0.0
    worst_ik_tag = ""
    for aname, adata in anims.items():
        ik_l_keys = adata.get("ik", {}).get("ik_leg_l", [])
        ik_r_keys = adata.get("ik", {}).get("ik_leg_r", [])
        all_t = [
            float(k["time"])
            for bdict in adata.get("bones", {}).values()
            for tlist in bdict.values()
            for k in tlist
        ]
        dur = max(all_t) if all_t else 1.0
        n_steps = int(round(dur / 0.02)) + 1
        for si in range(n_steps):
            t_q = min(dur, si * 0.02)
            wpos, _ = _eval_fk_world(skel_json, adata, t_q)
            mix_l = _sample_scalar_timeline(ik_l_keys, t_q, "mix", 1.0)
            mix_r = _sample_scalar_timeline(ik_r_keys, t_q, "mix", 1.0)
            if mix_l > 0.5:
                dl = dist2d(wpos["leg_l_thigh"], wpos["ik_foot_l"]) / max_l * 100.0
                if dl > worst_ik_pct:
                    worst_ik_pct, worst_ik_tag = dl, f"{aname}@{t_q:.2f}s L={dl:.2f}%"
                assert dl <= 97.8, f"GA-2 IK_L hyperextension in {aname}@{t_q:.2f}s: {dl:.2f}% > 97.8%!"
            if mix_r > 0.5:
                dr = dist2d(wpos["leg_r_thigh"], wpos["ik_foot_r"]) / max_r * 100.0
                if dr > worst_ik_pct:
                    worst_ik_pct, worst_ik_tag = dr, f"{aname}@{t_q:.2f}s R={dr:.2f}%"
                assert dr <= 97.8, f"GA-2 IK_R hyperextension in {aname}@{t_q:.2f}s: {dr:.2f}% > 97.8%!"

    # 5. card_backflip true +360 CCW somersault & IK constraint bendPositive=false check
    bf = anims["card_backflip"]
    bf_rots = [float(k["value"]) for k in bf["bones"]["body_root"]["rotate"]]
    assert max(bf_rots) >= 359.0 and 180.0 in bf_rots, f"card_backflip missing true +360 flip: {bf_rots}"
    for ikn in ("ik_leg_l", "ik_leg_r"):
        ik_keys = bf["ik"][ikn]
        assert all(k.get("bendPositive") is False for k in ik_keys), f"card_backflip {ikn} missing bendPositive=False!"
        assert min(float(k["mix"]) for k in ik_keys) == 0.0, f"card_backflip {ikn} never drops mix to 0.0!"
    for tfn in ("tf_foot_l_level", "tf_foot_r_level"):
        tf_keys = bf["transform"][tfn]
        assert all(float(k.get("mixX", 1.0)) == 0.0 for k in tf_keys), f"card_backflip {tfn} missing mixX=0.0!"

    # 6. Biomechanical Grounding, Balance & Hand-vs-Sleeve Safety Audit!
    def _solve_knee_ik(hip_xy: Tuple[float, float], ank_xy: Tuple[float, float], l1: float, l2: float) -> Tuple[Tuple[float, float], float]:
        dx, dy = ank_xy[0] - hip_xy[0], ank_xy[1] - hip_xy[1]
        d = max(1e-4, math.hypot(dx, dy))
        cos_k = max(-1.0, min(1.0, (l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2)))
        cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)))
        th = math.atan2(dy, dx) + math.acos(cos_a)
        return (hip_xy[0] + l1 * math.cos(th), hip_xy[1] + l1 * math.sin(th)), math.degrees(math.acos(cos_k))

    # 6a. die: genuine grounded 1-knee kneel (right knee resting near floor y<=48u, natural -24..-40 torso lean, gravity hair >=34 deg)
    die_hair = anims["die"]["bones"]["hair_back_root"]["rotate"][-1]["value"]
    assert die_hair >= 34.0, f"die hair_back_root gravity drape too low: {die_hair}"
    wp_die, wr_die = _eval_fk_world(skel_json, anims["die"], 0.88)
    rk_die, kr_die = _solve_knee_ik(wp_die["leg_r_thigh"], wp_die["ik_foot_r"], rig.bone_len["leg_r_thigh"], rig.bone_len["leg_r_shin"])
    assert 8.0 <= rk_die[1] <= 48.0, f"die right knee must be grounded near floor (got y={rk_die[1]:.1f})!"
    assert -40.0 <= wr_die["chest"] <= -22.0, f"die chest lean must be natural (got {wr_die['chest']:.1f} deg, not -70 bow)!"

    # 6b. hurt: rear right foot braced behind COM (KR >= 118 deg) & balanced torso recoil (+14..+28 deg)
    wp_hurt, wr_hurt = _eval_fk_world(skel_json, anims["hurt"], 0.14)
    _, kr_hurt = _solve_knee_ik(wp_hurt["leg_r_thigh"], wp_hurt["ik_foot_r"], rig.bone_len["leg_r_thigh"], rig.bone_len["leg_r_shin"])
    assert kr_hurt >= 118.0, f"hurt rear knee must stay braced (got KR={kr_hurt:.1f} deg, no forward limbo buckle)!"
    assert 14.0 <= wr_hurt["chest"] <= 28.0, f"hurt chest recoil out of balance range: {wr_hurt['chest']:.1f} deg!"

    # 6c. attack / card_strike / card_neutralize: tall crisp martial-arts lunge (KL in [92, 122] deg, chest lean -24..-36 deg)
    for la_name, t_peak in (("attack", 0.26), ("card_strike", 0.25), ("card_neutralize", 0.23)):
        wp_la, wr_la = _eval_fk_world(skel_json, anims[la_name], t_peak)
        _, kl_la = _solve_knee_ik(wp_la["leg_l_thigh"], wp_la["ik_foot_l"], rig.bone_len["leg_l_thigh"], rig.bone_len["leg_l_shin"])
        assert 92.0 <= kl_la <= 122.0, f"{la_name}@{t_peak}s front knee KL={kl_la:.1f} not in crisp martial lunge [92, 122]!"
        assert -36.0 <= wr_la["chest"] <= -24.0, f"{la_name}@{t_peak}s torso lean={wr_la['chest']:.1f} not in [-36, -24]!"

    # 6d. Bare Right-Shoulder Natural Envelope across ALL 17 animations (-28..+30 deg -> ZERO dislocated shoulder bulge!)
    for aname, adata in anims.items():
        for rk in adata.get("bones", {}).get("arm_r_upper", {}).get("rotate", []):
            v = float(rk["value"])
            assert -28.0 <= v <= 30.0, f"Bare right-shoulder distortion risk in {aname}@{rk['time']}s: arm_r_upper={v} not in [-28, +30]!"

    # 6e. ZERO Folded/Inverted Mesh Triangles on ALL Arms & Front Side Locks across ALL 17 animations (dense 0.04s sweep!)
    bones_list = [b["name"] for b in skel_json["bones"]]
    skin_att = skel_json["skins"][0]["attachments"]
    strict_meshes = ("arm_r_forearm_sleeve", "arm_l_upper", "arm_l_forearm_sleeve", "hair_side_lock_near", "hair_side_lock_far")
    for fa_name, fadata in anims.items():
        fdur = 0.0
        for bd in fadata.get("bones", {}).values():
            for tk in bd.values():
                if tk:
                    fdur = max(fdur, float(tk[-1]["time"]))
        n_st = max(1, int(fdur / 0.04))
        for si in range(n_st + 1):
            ft = min(fdur, si * 0.04)
            wp_f, wr_f = _eval_fk_world(skel_json, fadata, ft)
            for sm in strict_meshes:
                att = skin_att[sm][sm]
                vraw, tris = att["vertices"], att["triangles"]
                pts = []
                idx = 0
                while idx < len(vraw):
                    cnt = int(vraw[idx]); idx += 1
                    wx = wy = 0.0
                    for _ in range(cnt):
                        bi = int(vraw[idx]); lx = float(vraw[idx + 1]); ly = float(vraw[idx + 2]); w = float(vraw[idx + 3])
                        idx += 4
                        bn = bones_list[bi]
                        bx, by = wp_f[bn]
                        rad = math.radians(wr_f[bn])
                        wx += (bx + lx * math.cos(rad) - ly * math.sin(rad)) * w
                        wy += (by + lx * math.sin(rad) + ly * math.cos(rad)) * w
                    pts.append((wx, wy))
                pos_t = neg_t = 0
                for ti in range(0, len(tris), 3):
                    p0, p1, p2 = pts[tris[ti]], pts[tris[ti + 1]], pts[tris[ti + 2]]
                    a2 = (p1[0] - p0[0]) * (p2[1] - p0[1]) - (p1[1] - p0[1]) * (p2[0] - p0[0])
                    if a2 > 1e-4: pos_t += 1
                    elif a2 < -1e-4: neg_t += 1
                assert not (pos_t > 0 and neg_t > 0), f"FOLDED MESH TRIANGLE in {sm} during {fa_name}@{ft:.2f}s (pos={pos_t}, neg={neg_t})!"

    # 6f. Hand-vs-White-Lace-Sleeve Zero-Clipping Envelope across ALL hand-swap animations!
    for aname, adata in anims.items():
        sl = adata.get("slots", {})
        hr_swap_keys = sl.get("hand_r_swap", {}).get("attachment", [])
        hl_swap_keys = sl.get("hand_l_swap", {}).get("attachment", [])
        if hr_swap_keys:
            hr_rot_keys = adata.get("bones", {}).get("hand_r", {}).get("rotate", [])
            for rk in hr_rot_keys:
                tq = float(rk["time"])
                cur = None
                for ak in hr_swap_keys:
                    if float(ak["time"]) <= tq + 1e-6:
                        cur = ak["name"]
                if cur is not None:
                    assert abs(float(rk["value"])) <= 12.0, f"Hand-R sleeve clip risk in {aname}@{tq}s: hand_r={rk['value']} deg!"
        if hl_swap_keys:
            hl_rot_keys = adata.get("bones", {}).get("hand_l", {}).get("rotate", [])
            for rk in hl_rot_keys:
                tq = float(rk["time"])
                cur = None
                for ak in hl_swap_keys:
                    if float(ak["time"]) <= tq + 1e-6:
                        cur = ak["name"]
                if cur in ("hand_l_open_palm", "hand_l_point"):
                    assert -14.0 <= float(rk["value"]) <= 2.0, f"Hand-L cuff clip risk in {aname}@{tq}s ({cur}): hand_l={rk['value']} deg!"

    # 7. GA-3a / R53-D1 Hard Assert: card_survivor single card MUST stay >= 185u clear of head on EVERY frame!
    surv = anims["card_survivor"]
    surv_slots = surv.get("slots", {})
    min_surv_card_dist = 9999.0
    min_surv_tag = ""
    for step in range(48):
        t_q = step * 0.02
        wpos, _ = _eval_fk_world(skel_json, surv, t_q)
        hx, hy = wpos["head"]
        for cslot in ("vfx_card_01",):
            keys = surv_slots.get(cslot, {}).get("attachment", [])
            cur_att = None
            for k in keys:
                if float(k["time"]) <= t_q + 1e-6:
                    cur_att = k["name"]
            if cur_att is not None:
                d_card = dist2d(wpos[cslot], (hx, hy))
                if d_card < min_surv_card_dist:
                    min_surv_card_dist = d_card
                    min_surv_tag = f"{cslot}@{t_q:.2f}s d={d_card:.1f}"
                assert d_card >= 185.0, (
                    f"GA-3a VIOLATION in card_survivor@{t_q:.2f}s: {cslot}={wpos[cslot]} too close to head={(hx, hy)} (d={d_card:.1f} < 185.0)!"
                )

    # 8. GA-1 & GA-3b Hard Assert: slot blends & card_shiv normal-blend moon in clean dark sky
    slot_blend_map = {s["name"]: s.get("blend", "normal") for s in skel_json["slots"]}
    assert slot_blend_map["vfx_moon_easter"] == "normal", "GA-3b: vfx_moon_easter must use normal blend!"
    assert slot_blend_map["vfx_impact_shatter"] == "normal", "GA-1: vfx_impact_shatter must use normal blend!"
    assert slot_blend_map["vfx_impact_flash"] == "additive", "GA-1: vfx_impact_flash must use additive blend!"
    shiv_anim = anims["card_shiv"]
    for t_q in (0.18, 0.22, 0.24, 0.28, 0.34):
        wpos, _ = _eval_fk_world(skel_json, shiv_anim, t_q)
        assert wpos["vfx_moon_easter"][1] >= 700.0 and wpos["vfx_moon_easter"][0] >= 335.0, (
            f"GA-3b VIOLATION in card_shiv@{t_q:.2f}s: vfx_moon_easter={wpos['vfx_moon_easter']} not in clean upper-right dark sky!"
        )

    # 9. GA-3c Hard Assert: card_deadly_poison raised flask drop >= 145u above horizontal blade & normal blend!
    assert slot_blend_map["vfx_poison_stream"] == "normal", "GA-3c: vfx_poison_stream must use normal blend!"
    assert slot_blend_map["vfx_poison_blade"] == "normal", "GA-3c: vfx_poison_blade must use normal blend!"
    dp_anim = anims["card_deadly_poison"]
    wp_dp, wr_dp = _eval_fk_world(skel_json, dp_anim, 0.42)
    dp_tip_ang = wrap_deg(theta0_r + wr_dp["dagger_r"])
    dp_mid_y = wp_dp["dagger_r"][1] + 0.52 * len_r * math.sin(math.radians(dp_tip_ang))
    dp_drop = wp_dp["potion_flask_hand"][1] - dp_mid_y
    assert dp_drop >= 145.0, f"GA-3c VIOLATION: card_deadly_poison flask->blade drop={dp_drop:.1f} < 145.0!"
    stream_sy = _sample_vec2_timeline(dp_anim["bones"]["vfx_poison_stream"].get("scale", []), 0.42)[1] or 1.0
    stream_top_y = wp_dp["vfx_poison_stream"][1] + 21.2 * stream_sy
    assert stream_top_y < wp_dp["potion_flask_hand"][1], (
        f"GA-3c VIOLATION: vfx_poison_stream top ({stream_top_y:.1f}) exceeds flask center ({wp_dp['potion_flask_hand'][1]:.1f})!"
    )

    return {
        "blade_checks_passed": len(blade_report),
        "blade_samples": blade_report[:6],
        "worst_ik_pct": round(worst_ik_pct, 2),
        "worst_ik_tag": worst_ik_tag,
        "vfx_slots_hidden_rest": len(vfx_slot_names),
        "min_survivor_card_head_dist": round(min_surv_card_dist, 1),
        "min_survivor_tag": min_surv_tag,
        "deadly_poison_drop": round(dp_drop, 1),
    }


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for src, label in (
        (MANIFEST_PATH, "Gate #2B+ parts_manifest.json"),
        (ATLAS_SRC_PNG, "Gate #2B+ hakimi_parts_atlas.png"),
        (ATLAS_SRC_NORMAL, "Gate #2B+ hakimi_parts_atlas_normal.png"),
        (VFX_MANIFEST_PATH, "Gate #2C v2 vfx_manifest.json"),
        (OUT_VFX_PNG, "Page-2 hakimi_vfx.png"),
    ):
        if not src.exists():
            raise FileNotFoundError(f"Missing required asset {label}: {src}")

    # Byte-for-byte copy of locked color & 1:1 normal atlases (READ-ONLY source!)
    shutil.copy2(ATLAS_SRC_PNG, OUT_ATLAS_PNG)
    shutil.copy2(ATLAS_SRC_NORMAL, OUT_NORMAL_PNG)
    assert sha256_file(ATLAS_SRC_PNG) == sha256_file(OUT_ATLAS_PNG), "Color atlas copy mismatch!"
    assert sha256_file(ATLAS_SRC_NORMAL) == sha256_file(OUT_NORMAL_PNG), "Normal atlas copy mismatch!"

    write_png_import(OUT_ATLAS_PNG, uid="uid://bn8f816d0a6d8", fix_alpha_border=True)
    write_png_import(OUT_NORMAL_PNG, uid="uid://hakimi_norm001", fix_alpha_border=False)
    write_png_import(OUT_VFX_PNG, uid="uid://hakimi_vfx002", fix_alpha_border=False)

    bundle = build_skeleton()
    manifest = bundle["manifest"]
    vfx_manifest = bundle["vfx_manifest"]
    skel = bundle["skel_json"]
    ms = bundle["mesh_stats"]
    aud = bundle["audit"]

    write_spine_atlas(manifest, vfx_manifest, OUT_ATLAS_TXT)
    OUT_SPINE_JSON.write_text(json.dumps(skel, separators=(",", ":")), encoding="utf-8", newline="\n")
    write_skel_data_tres(OUT_SKEL_TRES)

    print("=== GeminiSilent Gate #2C v3 Flagship Prismatic Rig (Stage-2 Production) Built ===")
    print(f"  Output dir       : {OUT_DIR}")
    print(f"  Page-1 Color SHA : {sha256_file(OUT_ATLAS_PNG)[:16]} (4096x2048 immutable lossless)")
    print(f"  Page-1 Normal SHA: {sha256_file(OUT_NORMAL_PNG)[:16]} (4096x2048 immutable 1:1 tangent)")
    print(f"  Page-2 VFX SHA   : {sha256_file(OUT_VFX_PNG)[:16]} (2048x2048 lossless)")
    print(f"  Spine version    : {skel['skeleton']['spine']} | Height: {skel['skeleton']['height']} (0.29x = {TARGET_SPINE_HEIGHT*0.29:.1f}px)")
    print(f"  Bones            : {len(skel['bones'])} (82 char + {len(PAGE2_BACK_SLOTS)+len(PAGE2_FRONT_SLOTS)} GA-1 dual-layer VFX)")
    print(f"  Slots            : {len(skel['slots'])} | Meshes: {ms['count']} ({ms['verts']} verts, {ms['tris']} tris)")
    print(f"  IK / Transform   : {len(skel['ik'])} 2-Bone IK legs | {len(skel['transform'])} Foot-Level constraints")
    print(f"  Eye clip masks   : 2 (eye_r_clip, eye_l_clip)")
    print(f"  Spine events     : {list(skel['events'].keys())}")
    print(f"  Animations ({len(skel['animations'])})  : {list(skel['animations'].keys())}")
    print(f"  Gate-A Self-Audit: PASS ({aud['blade_checks_passed']} outward blade checks, worst IK={aud['worst_ik_tag']}, surv_min_d={aud['min_survivor_card_head_dist']}u, dp_drop={aud['deadly_poison_drop']}u)")
    print(f"  JSON size        : {OUT_SPINE_JSON.stat().st_size / 1024.0:.1f} KB")


if __name__ == "__main__":
    main()
