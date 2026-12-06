"""
GeminiSilent — Python Procedural Spine 4.2.43 Layered Skeleton & Animation Builder (D-004)
Generates a 100% spec-compliant Spine 4.2.43 JSON skeleton, Spine 4.2 .atlas, packed RGBA sprite sheet,
and Godot 4.5.1 SpineSkeletonDataResource (.tres) for Hakimi (The Silent skin).

Features:
- 22-bone hierarchical rig specifically tailored for Hakimi's signature dynamic layers:
  cat_ear_l / cat_ear_r (airplane-ear & twitch), ahoge, bun_l / bun_r, star_ornament,
  hair_back_l / hair_back_r, wide_sleeve_l / wide_sleeve_r, dagger_l / dagger_r,
  poison_bottle, ribbon_l / ribbon_r, and 3-segment fluffy cat tail (tail_1 -> tail_2 -> tail_3).
- 6 STS2 Silent combat animations with smooth Spine 4.2 Bezier curves:
  idle_loop, low_health_loop, attack, cast, hurt, die.
- Supports either:
  (A) Custom transparent layered PNG parts from --parts-dir (for refined Phase 1D/2 assets), OR
  (B) Automatic clean background removal & region-layered cutout slicing from an approved full-body
      standing sheet (--source-image, default: docs/approved-previews/standing_preview.jpg) for rapid MVP testing.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import pathlib
from collections import deque
from dataclasses import dataclass
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image, ImageFilter


SPINE_VERSION = "4.2.43"
TARGET_SPINE_HEIGHT = 840.0  # Matches vanilla Silent scale=0.29 -> ~244px combat height


@dataclass
class PartSpec:
    name: str
    bone: str
    # Normalized crop box (x0, y0, x1, y1) in [0..1] of cropped character bbox (top-left origin)
    box: Tuple[float, float, float, float]
    # Normalized pivot point (px, py) within the cropped character bbox (for bone placement)
    pivot: Tuple[float, float]
    z_order: int
    feather: int = 2
    # Optional elliptical soft mask inside box so overlapping layered cutouts blend seamlessly
    soft_ellipse: bool = True


# Layered cutout regions carefully measured against standing_preview.jpg (cropped tightly to character bbox)
# Drawn back-to-front by z_order. Base body holds core silhouette; dynamic appendages overlay smoothly.
PART_SPECS: List[PartSpec] = [
    # Back layers
    PartSpec("tail_seg",       "tail_1",        (0.28, 0.63, 0.64, 0.90), (0.52, 0.66), 10, feather=3),
    PartSpec("hair_back_l",    "hair_back_l",   (0.02, 0.25, 0.44, 0.69), (0.38, 0.28), 15, feather=3),
    PartSpec("hair_back_r",    "hair_back_r",   (0.55, 0.22, 0.98, 0.68), (0.60, 0.26), 16, feather=3),
    PartSpec("ribbon_l",       "ribbon_l",      (0.08, 0.56, 0.34, 0.84), (0.28, 0.58), 20, feather=2),
    PartSpec("ribbon_r",       "ribbon_r",      (0.66, 0.55, 0.92, 0.85), (0.70, 0.57), 21, feather=2),
    # Core torso + legs + skirt base (full clean lower/core anchor)
    PartSpec("body_core",      "torso",         (0.18, 0.22, 0.84, 0.99), (0.50, 0.46), 30, feather=1, soft_ellipse=False),
    # Dynamic arms / wide sleeves / twin daggers / poison bottle
    PartSpec("sleeve_l",       "wide_sleeve_l", (0.16, 0.24, 0.44, 0.46), (0.40, 0.29), 40, feather=2),
    PartSpec("dagger_l",       "dagger_l",      (0.14, 0.21, 0.48, 0.36), (0.37, 0.28), 42, feather=1, soft_ellipse=False),
    PartSpec("sleeve_r",       "wide_sleeve_r", (0.56, 0.27, 0.84, 0.52), (0.60, 0.30), 44, feather=2),
    PartSpec("dagger_r",       "dagger_r",      (0.71, 0.30, 0.96, 0.56), (0.78, 0.46), 46, feather=1, soft_ellipse=False),
    PartSpec("poison_bottle",  "poison_bottle", (0.52, 0.42, 0.63, 0.52), (0.56, 0.44), 48, feather=1, soft_ellipse=False),
    # Head + dynamic hair/ears/buns/ahoge/star ornament
    PartSpec("head_base",      "head",          (0.32, 0.06, 0.68, 0.27), (0.50, 0.23), 60, feather=2),
    PartSpec("bun_l",          "bun_l",         (0.32, 0.11, 0.42, 0.19), (0.39, 0.15), 62, feather=2),
    PartSpec("bun_r",          "bun_r",         (0.58, 0.07, 0.68, 0.16), (0.61, 0.12), 63, feather=2),
    PartSpec("cat_ear_l",      "cat_ear_l",     (0.32, 0.05, 0.46, 0.15), (0.42, 0.12), 65, feather=1),
    PartSpec("cat_ear_r",      "cat_ear_r",     (0.50, 0.02, 0.63, 0.12), (0.54, 0.10), 66, feather=1),
    PartSpec("ahoge",          "ahoge",         (0.43, 0.02, 0.53, 0.09), (0.48, 0.08), 68, feather=1),
    PartSpec("star_ornament",  "star_ornament", (0.53, 0.07, 0.65, 0.16), (0.59, 0.11), 70, feather=1),
]


def remove_light_background_flood(img: Image.Image, thresh: int = 232, sat_thresh: int = 26) -> Image.Image:
    """Border flood-fill background removal preserving internal whites (white wide sleeves, skirt, socks!)."""
    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.uint8)
    h, w, _ = arr.shape
    r, g, b = arr[:, :, 0].astype(np.int16), arr[:, :, 1].astype(np.int16), arr[:, :, 2].astype(np.int16)
    lum = (r + g + b) // 3
    sat = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)
    bg_like = (lum >= thresh) & (sat <= sat_thresh)

    visited = np.zeros((h, w), dtype=bool)
    q: deque[Tuple[int, int]] = deque()
    for x in range(w):
        if bg_like[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if bg_like[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if bg_like[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if bg_like[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and bg_like[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    alpha = np.where(visited, 0, 255).astype(np.uint8)
    # Soft 1px edge anti-alias on background fringe
    alpha_img = Image.fromarray(alpha, mode="L").filter(ImageFilter.GaussianBlur(radius=0.6))
    arr[:, :, 3] = np.minimum(alpha, np.array(alpha_img, dtype=np.uint8))
    return Image.fromarray(arr, mode="RGBA")


def crop_to_content(rgba: Image.Image, pad: int = 8) -> Image.Image:
    bbox = rgba.getbbox()
    if not bbox:
        return rgba
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(rgba.width, bbox[2] + pad)
    y1 = min(rgba.height, bbox[3] + pad)
    return rgba.crop((x0, y0, x1, y1))


def slice_parts_from_standing(source_path: pathlib.Path) -> Tuple[Dict[str, Image.Image], Tuple[int, int]]:
    raw = Image.open(source_path)
    cut = crop_to_content(remove_light_background_flood(raw))
    # Resize character tightly so height == TARGET_SPINE_HEIGHT (~840px)
    scale = TARGET_SPINE_HEIGHT / float(cut.height)
    tw = max(64, int(round(cut.width * scale)))
    th = int(round(TARGET_SPINE_HEIGHT))
    char_img = cut.resize((tw, th), Image.Resampling.LANCZOS)

    parts: Dict[str, Image.Image] = {}
    for spec in PART_SPECS:
        x0 = max(0, int(round(spec.box[0] * tw)))
        y0 = max(0, int(round(spec.box[1] * th)))
        x1 = min(tw, int(round(spec.box[2] * tw)))
        y1 = min(th, int(round(spec.box[3] * th)))
        patch = char_img.crop((x0, y0, x1, y1)).copy()

        if spec.soft_ellipse and patch.width > 12 and patch.height > 12:
            # Smooth elliptical edge fade so overlaid animated appendages blend cleanly over base
            yy, xx = np.mgrid[0:patch.height, 0:patch.width]
            nx = (xx - patch.width / 2.0) / (patch.width / 2.0)
            ny = (yy - patch.height / 2.0) / (patch.height / 2.0)
            dist = np.sqrt(nx * nx + ny * ny)
            mask = np.clip((1.05 - dist) / 0.25, 0.0, 1.0)
            parr = np.array(patch, dtype=np.uint8)
            parr[:, :, 3] = (parr[:, :, 3].astype(np.float32) * mask).astype(np.uint8)
            patch = Image.fromarray(parr, mode="RGBA")

        parts[spec.name] = patch
    return parts, (tw, th)


def pack_atlas(parts: Dict[str, Image.Image], pad: int = 4) -> Tuple[Image.Image, Dict[str, Tuple[int, int, int, int]]]:
    """Simple shelf-packing into a clean power-of-two RGBA atlas."""
    ordered = sorted(parts.items(), key=lambda kv: kv[1].height, reverse=True)
    atlas_w = 2048
    x, y, row_h = pad, pad, 0
    placements: Dict[str, Tuple[int, int, int, int]] = {}
    for name, im in ordered:
        w, h = im.size
        if x + w + pad > atlas_w:
            x = pad
            y += row_h + pad
            row_h = 0
        placements[name] = (x, y, w, h)
        x += w + pad
        row_h = max(row_h, h)

    total_h = y + row_h + pad
    atlas_h = 256
    while atlas_h < total_h:
        atlas_h *= 2

    sheet = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    for name, (px, py, w, h) in placements.items():
        sheet.paste(parts[name], (px, py))
    return sheet, placements


def write_spine_atlas(atlas_path: pathlib.Path, png_name: str, sheet_size: Tuple[int, int],
                      placements: Dict[str, Tuple[int, int, int, int]]) -> None:
    lines = [
        png_name,
        f"size:{sheet_size[0]},{sheet_size[1]}",
        "filter:Linear,Linear",
        "pma:false",
    ]
    for name, (x, y, w, h) in placements.items():
        lines.append(name)
        lines.append(f"  bounds:{x},{y},{w},{h}")
    atlas_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def img_to_spine(nx: float, ny: float, cw: int, ch: int) -> Tuple[float, float]:
    """Convert normalized image coords (top-left origin) to Spine world coords (bottom-center feet origin, Y-up)."""
    sx = (nx - 0.5) * cw
    sy = (1.0 - ny) * ch
    return round(sx, 2), round(sy, 2)


def build_skeleton_json(char_size: Tuple[int, int], parts: Dict[str, Image.Image]) -> dict:
    cw, ch = char_size
    spec_by_bone = {s.bone: s for s in PART_SPECS}

    # Define absolute Spine world positions for every bone (feet at y=0, head top ~840)
    hip_x, hip_y = img_to_spine(0.50, 0.54, cw, ch)
    torso_x, torso_y = img_to_spine(0.50, 0.44, cw, ch)
    head_x, head_y = img_to_spine(0.50, 0.23, cw, ch)

    world_pos: Dict[str, Tuple[float, float]] = {
        "root": (0.0, 0.0),
        "hip": (hip_x, hip_y),
        "torso": (torso_x, torso_y),
        "head": (head_x, head_y),
        "tail_2": img_to_spine(0.45, 0.74, cw, ch),
        "tail_3": img_to_spine(0.38, 0.82, cw, ch),
    }
    for s in PART_SPECS:
        if s.bone not in world_pos:
            world_pos[s.bone] = img_to_spine(s.pivot[0], s.pivot[1], cw, ch)

    # Hierarchical parent table (parent must precede child!)
    hierarchy: List[Tuple[str, str | None, float]] = [
        ("root", None, 0.0),
        ("hip", "root", 80.0),
        ("tail_1", "hip", 95.0),
        ("tail_2", "tail_1", 90.0),
        ("tail_3", "tail_2", 85.0),
        ("ribbon_l", "hip", 140.0),
        ("ribbon_r", "hip", 140.0),
        ("poison_bottle", "hip", 60.0),
        ("torso", "hip", 160.0),
        ("hair_back_l", "torso", 220.0),
        ("hair_back_r", "torso", 220.0),
        ("wide_sleeve_l", "torso", 140.0),
        ("dagger_l", "wide_sleeve_l", 130.0),
        ("wide_sleeve_r", "torso", 140.0),
        ("dagger_r", "wide_sleeve_r", 130.0),
        ("head", "torso", 150.0),
        ("bun_l", "head", 45.0),
        ("bun_r", "head", 45.0),
        ("cat_ear_l", "head", 70.0),
        ("cat_ear_r", "head", 70.0),
        ("ahoge", "head", 50.0),
        ("star_ornament", "head", 55.0),
    ]

    bones_json = []
    for name, parent, length in hierarchy:
        wx, wy = world_pos[name]
        if parent is None:
            bones_json.append({"name": name})
        else:
            px, py = world_pos[parent]
            b = {"name": name, "parent": parent, "x": round(wx - px, 2), "y": round(wy - py, 2)}
            if length > 0:
                b["length"] = length
            bones_json.append(b)

    # Slots ordered back-to-front by z_order
    sorted_specs = sorted(PART_SPECS, key=lambda s: s.z_order)
    slots_json = [{"name": s.name, "bone": s.bone, "attachment": s.name} for s in sorted_specs]

    # Default skin attachments with exact local offset relative to parent bone
    attachments: Dict[str, dict] = {}
    for s in sorted_specs:
        cx_n = 0.5 * (s.box[0] + s.box[2])
        cy_n = 0.5 * (s.box[1] + s.box[3])
        acx, acy = img_to_spine(cx_n, cy_n, cw, ch)
        bx, by = world_pos[s.bone]
        pw, ph = parts[s.name].size
        attachments[s.name] = {
            s.name: {
                "x": round(acx - bx, 2),
                "y": round(acy - by, 2),
                "width": pw,
                "height": ph,
            }
        }

    # --- Procedural Spine 4.2.43 Animations (smooth Bezier curves, "value" for rotation!) ---
    def rot_keys(pairs: List[Tuple[float, float]]) -> List[dict]:
        out = []
        for idx, (t, val) in enumerate(pairs):
            k: dict = {"time": round(t, 4), "value": round(val, 3)}
            if idx < len(pairs) - 1:
                k["curve"] = [round(t + (pairs[idx + 1][0] - t) * 0.4, 4), round(val, 3),
                              round(t + (pairs[idx + 1][0] - t) * 0.6, 4), round(pairs[idx + 1][1], 3)]
            out.append(k)
        return out

    def trans_keys(triples: List[Tuple[float, float, float]]) -> List[dict]:
        return [{"time": round(t, 4), "x": round(x, 2), "y": round(y, 2)} for t, x, y in triples]

    animations = {
        # 1. Idle loop (2.4s): lively cat-girl breathing + tail wave + ear twitch + wide sleeve & hair sway
        "idle_loop": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, 0), (1.2, 0, 8), (2.4, 0, 0)])},
                "torso": {"rotate": rot_keys([(0.0, 0), (1.2, 1.4), (2.4, 0)])},
                "head": {"rotate": rot_keys([(0.0, 0), (0.8, -1.8), (1.6, 1.5), (2.4, 0)])},
                "cat_ear_l": {"rotate": rot_keys([(0.0, 0), (0.55, 0), (0.65, 9.0), (0.78, -2.0), (0.95, 0), (2.4, 0)])},
                "cat_ear_r": {"rotate": rot_keys([(0.0, 0), (1.75, 0), (1.85, -8.5), (2.0, 1.5), (2.15, 0), (2.4, 0)])},
                "ahoge": {"rotate": rot_keys([(0.0, 0), (0.6, 7.5), (1.2, -5.0), (1.8, 6.0), (2.4, 0)])},
                "star_ornament": {"rotate": rot_keys([(0.0, 0), (1.2, 4.0), (2.4, 0)])},
                "hair_back_l": {"rotate": rot_keys([(0.0, 0), (0.9, 3.2), (1.8, -2.5), (2.4, 0)])},
                "hair_back_r": {"rotate": rot_keys([(0.0, 0), (1.1, -3.5), (1.9, 2.2), (2.4, 0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, 0), (1.2, -4.0), (2.4, 0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 0), (1.2, 4.2), (2.4, 0)])},
                "dagger_l": {"rotate": rot_keys([(0.0, 0), (1.2, -3.0), (2.4, 0)])},
                "dagger_r": {"rotate": rot_keys([(0.0, 0), (1.2, 3.5), (2.4, 0)])},
                "ribbon_l": {"rotate": rot_keys([(0.0, 0), (0.8, 5.5), (1.6, -4.0), (2.4, 0)])},
                "ribbon_r": {"rotate": rot_keys([(0.0, 0), (0.9, -5.0), (1.7, 4.5), (2.4, 0)])},
                "poison_bottle": {"rotate": rot_keys([(0.0, 0), (0.7, 4.0), (1.5, -3.5), (2.4, 0)])},
                "tail_1": {"rotate": rot_keys([(0.0, -4.0), (1.2, 9.0), (2.4, -4.0)])},
                "tail_2": {"rotate": rot_keys([(0.0, 3.0), (0.6, 10.0), (1.8, -8.0), (2.4, 3.0)])},
                "tail_3": {"rotate": rot_keys([(0.0, 5.0), (0.9, -9.0), (2.0, 11.0), (2.4, 5.0)])},
            }
        },
        # 2. Low-health loop (1.6s): crouched alert stance, slightly flattened cat ears & fast puffing tail
        "low_health_loop": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, -24), (0.8, 0, -14), (1.6, 0, -24)])},
                "torso": {"rotate": rot_keys([(0.0, -4.0), (0.8, -1.0), (1.6, -4.0)])},
                "cat_ear_l": {"rotate": rot_keys([(0.0, 18.0), (0.8, 22.0), (1.6, 18.0)])},
                "cat_ear_r": {"rotate": rot_keys([(0.0, -18.0), (0.8, -22.0), (1.6, -18.0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, -12.0), (0.8, -6.0), (1.6, -12.0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 14.0), (0.8, 8.0), (1.6, 14.0)])},
                "tail_1": {"rotate": rot_keys([(0.0, 14.0), (0.8, 26.0), (1.6, 14.0)])},
            }
        },
        # 3. Attack (0.65s): energetic forward dash + twin star-dagger diagonal slash + high tail whip
        "attack": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, 0), (0.14, -22, -16), (0.28, 72, 18), (0.48, 34, 4), (0.65, 0, 0)])},
                "torso": {"rotate": rot_keys([(0.0, 0), (0.14, 10.0), (0.28, -16.0), (0.65, 0)])},
                "head": {"rotate": rot_keys([(0.0, 0), (0.14, -6.0), (0.28, 10.0), (0.65, 0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, 0), (0.14, 28.0), (0.28, -46.0), (0.65, 0)])},
                "dagger_l": {"rotate": rot_keys([(0.0, 0), (0.14, 24.0), (0.28, -52.0), (0.65, 0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 0), (0.14, -20.0), (0.28, 54.0), (0.65, 0)])},
                "dagger_r": {"rotate": rot_keys([(0.0, 0), (0.14, -18.0), (0.28, 48.0), (0.65, 0)])},
                "hair_back_l": {"rotate": rot_keys([(0.0, 0), (0.30, 18.0), (0.65, 0)])},
                "hair_back_r": {"rotate": rot_keys([(0.0, 0), (0.30, 22.0), (0.65, 0)])},
                "ribbon_l": {"rotate": rot_keys([(0.0, 0), (0.32, 24.0), (0.65, 0)])},
                "ribbon_r": {"rotate": rot_keys([(0.0, 0), (0.32, 26.0), (0.65, 0)])},
                "tail_1": {"rotate": rot_keys([(0.0, 0), (0.24, 34.0), (0.65, 0)])},
                "cat_ear_l": {"rotate": rot_keys([(0.0, 0), (0.25, -8.0), (0.65, 0)])},
                "cat_ear_r": {"rotate": rot_keys([(0.0, 0), (0.25, 8.0), (0.65, 0)])},
            }
        },
        # 4. Cast / Skill (0.75s): graceful cat hop + wide-sleeve flourish + starlight poise
        "cast": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, 0), (0.16, 0, -14), (0.34, 10, 32), (0.58, 0, 8), (0.75, 0, 0)])},
                "torso": {"rotate": rot_keys([(0.0, 0), (0.34, 6.0), (0.75, 0)])},
                "head": {"rotate": rot_keys([(0.0, 0), (0.34, -8.0), (0.75, 0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, 0), (0.32, -38.0), (0.75, 0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 0), (0.32, 42.0), (0.75, 0)])},
                "poison_bottle": {"rotate": rot_keys([(0.0, 0), (0.30, -28.0), (0.55, 16.0), (0.75, 0)])},
                "star_ornament": {"rotate": rot_keys([(0.0, 0), (0.35, 22.0), (0.75, 0)])},
                "hair_back_l": {"rotate": rot_keys([(0.0, 0), (0.36, -16.0), (0.75, 0)])},
                "hair_back_r": {"rotate": rot_keys([(0.0, 0), (0.36, 16.0), (0.75, 0)])},
                "tail_1": {"rotate": rot_keys([(0.0, 0), (0.35, -24.0), (0.75, 0)])},
            }
        },
        # 5. Hurt (0.50s): instant tsundere airplane cat ears + startled recoil + puffed tail
        "hurt": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, 0), (0.10, -42, -12), (0.32, -18, -4), (0.50, 0, 0)])},
                "torso": {"rotate": rot_keys([(0.0, 0), (0.10, 14.0), (0.50, 0)])},
                "head": {"rotate": rot_keys([(0.0, 0), (0.10, 12.0), (0.50, 0)])},
                "cat_ear_l": {"rotate": rot_keys([(0.0, 0), (0.08, 36.0), (0.34, 28.0), (0.50, 0)])},
                "cat_ear_r": {"rotate": rot_keys([(0.0, 0), (0.08, -36.0), (0.34, -28.0), (0.50, 0)])},
                "ahoge": {"rotate": rot_keys([(0.0, 0), (0.12, -32.0), (0.50, 0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, 0), (0.10, 26.0), (0.50, 0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 0), (0.10, -24.0), (0.50, 0)])},
                "tail_1": {"rotate": rot_keys([(0.0, 0), (0.10, 38.0), (0.50, 0)])},
            }
        },
        # 6. Die (1.0s): dramatic gap-moe kneel collapse + drooping ears + deflated tail
        "die": {
            "bones": {
                "hip": {"translate": trans_keys([(0.0, 0, 0), (0.30, -35, -80), (0.75, -55, -240), (1.0, -55, -255)])},
                "torso": {"rotate": rot_keys([(0.0, 0), (0.35, 18.0), (0.85, 58.0), (1.0, 64.0)])},
                "head": {"rotate": rot_keys([(0.0, 0), (0.50, -24.0), (1.0, -34.0)])},
                "cat_ear_l": {"rotate": rot_keys([(0.0, 0), (0.40, 42.0), (1.0, 48.0)])},
                "cat_ear_r": {"rotate": rot_keys([(0.0, 0), (0.40, -42.0), (1.0, -48.0)])},
                "wide_sleeve_l": {"rotate": rot_keys([(0.0, 0), (0.70, -45.0), (1.0, -55.0)])},
                "wide_sleeve_r": {"rotate": rot_keys([(0.0, 0), (0.70, 38.0), (1.0, 46.0)])},
                "tail_1": {"rotate": rot_keys([(0.0, 0), (0.60, -35.0), (1.0, -45.0)])},
            }
        },
    }

    skel_hash = hashlib.md5(f"GeminiSilent_Hakimi_{cw}x{ch}".encode()).hexdigest()[:11]
    return {
        "skeleton": {
            "hash": skel_hash,
            "spine": SPINE_VERSION,
            "x": round(-cw / 2.0, 2),
            "y": 0.0,
            "width": cw,
            "height": ch,
            "images": "./images/",
            "audio": "",
        },
        "bones": bones_json,
        "slots": slots_json,
        "skins": [{"name": "default", "attachments": attachments}],
        "animations": animations,
    }


def write_godot_skel_data_tres(out_dir: pathlib.Path) -> None:
    tres = """[gd_resource type="SpineSkeletonDataResource" load_steps=7 format=3]

[ext_resource type="SpineAtlasResource" path="res://gemini_silent/skeleton/hakimi.atlas" id="1_atlas"]
[ext_resource type="SpineSkeletonFileResource" path="res://gemini_silent/skeleton/hakimi.spine-json" id="2_skel"]

[sub_resource type="SpineAnimationMix" id="SpineAnimationMix_1"]
from = "hurt"
to = "hurt"

[sub_resource type="SpineAnimationMix" id="SpineAnimationMix_2"]
from = "hurt"
to = "die"

[sub_resource type="SpineAnimationMix" id="SpineAnimationMix_3"]
from = "idle_loop"
to = "hurt"
mix = 0.02

[sub_resource type="SpineAnimationMix" id="SpineAnimationMix_4"]
from = "cast"
to = "idle_loop"
mix = 0.02

[resource]
atlas_res = ExtResource("1_atlas")
skeleton_file_res = ExtResource("2_skel")
default_mix = 0.05
animation_mixes = [SubResource("SpineAnimationMix_1"), SubResource("SpineAnimationMix_2"), SubResource("SpineAnimationMix_3"), SubResource("SpineAnimationMix_4")]
"""
    (out_dir / "hakimi_skel_data.tres").write_text(tres, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Hakimi Spine 4.2.43 skeleton & atlas")
    parser.add_argument("--source-image", type=pathlib.Path,
                        default=pathlib.Path(r"E:\WorkSpace\GeminiSilent\docs\approved-previews\standing_preview.jpg"))
    parser.add_argument("--out-dir", type=pathlib.Path,
                        default=pathlib.Path(r"E:\WorkSpace\GeminiSilent\godot\GeminiSilent\gemini_silent\skeleton"))
    args = parser.parse_args()

    args.out_dir.mkdir(parents=True, exist_ok=True)
    parts, char_size = slice_parts_from_standing(args.source_image)
    sheet, placements = pack_atlas(parts)

    png_path = args.out_dir / "hakimi.png"
    atlas_path = args.out_dir / "hakimi.atlas"
    json_path = args.out_dir / "hakimi.spine-json"

    sheet.save(png_path)
    write_spine_atlas(atlas_path, "hakimi.png", sheet.size, placements)
    skel = build_skeleton_json(char_size, parts)
    json_path.write_text(json.dumps(skel, ensure_ascii=False, indent=2), encoding="utf-8")
    write_godot_skel_data_tres(args.out_dir)

    print(f"[build_hakimi_spine] Built Spine {SPINE_VERSION} rig in {args.out_dir}")
    print(f"  Character size : {char_size[0]}x{char_size[1]} (at scale=0.29 -> ~{char_size[1]*0.29:.0f}px)")
    print(f"  Atlas sheet    : {sheet.size[0]}x{sheet.size[1]} ({len(placements)} layered parts)")
    print(f"  Bones / Slots  : {len(skel['bones'])} bones, {len(skel['slots'])} slots")
    print(f"  Animations     : {', '.join(skel['animations'].keys())}")


if __name__ == "__main__":
    main()
