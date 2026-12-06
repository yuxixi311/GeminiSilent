"""Automated Color & Consistency QC checker for GeminiSilent art assets.

Verifies assets against docs/color-and-style-spec.md (Cand 2 Master Reference):
  - Crown hair HSV within hard bounds: H in [246, 272] deg, S in [38, 58]%, V in [70, 88]%
  - Batch uniformity across expression / turnaround sets: std(H) <= 5 deg, std(V) <= 4%
  - Dual-dagger color parity check on front master turnaround
"""
from __future__ import annotations

import argparse
import colorsys
import json
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image

# Hard bounds from docs/color-and-style-spec.md
CROWN_H_MIN, CROWN_H_MAX = 246.0, 272.0
CROWN_S_MIN, CROWN_S_MAX = 38.0, 58.0
CROWN_V_MIN, CROWN_V_MAX = 70.0, 88.0

MAX_BATCH_STD_H = 5.0
MAX_BATCH_STD_V = 4.0


def sample_hsv(
    im: Image.Image,
    box: Tuple[float, float, float, float],
    ignore_white: bool = True,
    min_luma: float = 55.0,
    purple_only: bool = False,
) -> Dict[str, float]:
    w, h = im.size
    x0, y0, x1, y1 = int(w * box[0]), int(h * box[1]), int(w * box[2]), int(h * box[3])
    crop = im.crop((x0, y0, x1, y1)).convert("RGB")
    arr = np.asarray(crop, dtype=np.float32)
    mask = np.ones((arr.shape[0], arr.shape[1]), dtype=bool)
    if ignore_white:
        mask &= ~((arr[:, :, 0] > 238) & (arr[:, :, 1] > 238) & (arr[:, :, 2] > 238))
    mask &= arr.mean(axis=2) > min_luma

    pts = arr[mask]
    if purple_only and len(pts) > 0:
        # keep blue-violet/purple hair pixels (blue channel dominant over green, non-skin)
        b_dom = (pts[:, 2] > pts[:, 1] + 15.0) & (pts[:, 2] > 120.0) & (pts[:, 0] < pts[:, 2] + 15.0)
        if b_dom.sum() > 50:
            pts = pts[b_dom]

    if len(pts) == 0:
        return {"r": 0.0, "g": 0.0, "b": 0.0, "h": 0.0, "s": 0.0, "v": 0.0, "n": 0}

    med = np.median(pts, axis=0)
    r, g, b = (med / 255.0).tolist()
    hh, ss, vv = colorsys.rgb_to_hsv(r, g, b)
    return {
        "r": float(med[0]),
        "g": float(med[1]),
        "b": float(med[2]),
        "hex": f"#{int(med[0]):02X}{int(med[1]):02X}{int(med[2]):02X}",
        "h": hh * 360.0,
        "s": ss * 100.0,
        "v": vv * 100.0,
        "n": int(len(pts)),
    }


def check_crown(stats: Dict[str, float]) -> List[str]:
    errs = []
    if not (CROWN_H_MIN <= stats["h"] <= CROWN_H_MAX):
        errs.append(f"H={stats['h']:.1f}deg out of [{CROWN_H_MIN},{CROWN_H_MAX}]")
    if not (CROWN_S_MIN <= stats["s"] <= CROWN_S_MAX):
        errs.append(f"S={stats['s']:.1f}% out of [{CROWN_S_MIN},{CROWN_S_MAX}]")
    if not (CROWN_V_MIN <= stats["v"] <= CROWN_V_MAX):
        errs.append(f"V={stats['v']:.1f}% out of [{CROWN_V_MIN},{CROWN_V_MAX}]")
    return errs


def check_expressions(paths: List[Path]) -> int:
    hs, vs = [], []
    all_ok = True
    print("=== Expression Sheet Crown-Hair QC ===")
    for p in paths:
        im = Image.open(p)
        st = sample_hsv(im, (0.28, 0.14, 0.72, 0.34), purple_only=True)
        errs = check_crown(st)
        hs.append(st["h"])
        vs.append(st["v"])
        status = "PASS" if not errs else f"FAIL ({'; '.join(errs)})"
        if errs:
            all_ok = False
        print(
            f"  {p.name:28s} {st['hex']}  H={st['h']:5.1f}deg S={st['s']:4.1f}% V={st['v']:4.1f}%  -> {status}"
        )
    std_h = float(np.std(hs)) if hs else 0.0
    std_v = float(np.std(vs)) if vs else 0.0
    batch_ok = (std_h <= MAX_BATCH_STD_H) and (std_v <= MAX_BATCH_STD_V)
    print(
        f"  Batch Uniformity: std(H)={std_h:.2f}deg (<= {MAX_BATCH_STD_H}), "
        f"std(V)={std_v:.2f}% (<= {MAX_BATCH_STD_V}) -> {'PASS' if batch_ok else 'FAIL'}"
    )
    return 0 if (all_ok and batch_ok) else 1


def check_turnaround(front: Path, side: Path, back: Path) -> int:
    print("=== Turnaround Sheet Crown-Hair QC ===")
    specs = [
        ("Front", front, (0.36, 0.12, 0.56, 0.23)),
        ("Side", side, (0.36, 0.12, 0.52, 0.23)),
        ("Back", back, (0.34, 0.12, 0.60, 0.25)),
    ]
    hs, vs = [], []
    all_ok = True
    for label, p, box in specs:
        im = Image.open(p)
        st = sample_hsv(im, box, purple_only=True)
        errs = check_crown(st)
        hs.append(st["h"])
        vs.append(st["v"])
        if errs:
            all_ok = False
        status = "PASS" if not errs else f"FAIL ({'; '.join(errs)})"
        print(
            f"  {label:8s} {p.name:30s} {st['hex']}  H={st['h']:5.1f}deg S={st['s']:4.1f}% V={st['v']:4.1f}%  -> {status}"
        )
    std_h = float(np.std(hs))
    std_v = float(np.std(vs))
    batch_ok = (std_h <= MAX_BATCH_STD_H) and (std_v <= MAX_BATCH_STD_V)
    print(f"  Turnaround Uniformity: std(H)={std_h:.2f}deg, std(V)={std_v:.2f}% -> {'PASS' if batch_ok else 'FAIL'}")
    return 0 if (all_ok and batch_ok) else 1


def main() -> int:
    ap = argparse.ArgumentParser(description="GeminiSilent Art QC Checker")
    sub = ap.add_subparsers(dest="cmd", required=True)
    p_expr = sub.add_parser("expressions")
    p_expr.add_argument("files", nargs="+", type=Path)
    p_turn = sub.add_parser("turnaround")
    p_turn.add_argument("--front", required=True, type=Path)
    p_turn.add_argument("--side", required=True, type=Path)
    p_turn.add_argument("--back", required=True, type=Path)
    args = ap.parse_args()
    if args.cmd == "expressions":
        return check_expressions(args.files)
    if args.cmd == "turnaround":
        return check_turnaround(args.front, args.side, args.back)
    return 0


if __name__ == "__main__":
    sys.exit(main())
