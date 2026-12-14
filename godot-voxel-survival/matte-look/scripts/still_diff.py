#!/usr/bin/env python3
"""Compare stills: two PNGs, or two folders matched by file name.

Prints per image: mean signed difference, mean absolute difference, p95 and
max absolute difference (8-bit units over RGB), PSNR, and pixels changed by
more than --threshold. Optional region of interest. Use it to prove "no
visible change" against a baseline (same-shader runs of one scene differed
by about 0.001 mean on an integrated GPU), or to quote the size of an
intended change per region.

Usage:
  still_diff.py base.png cand.png [--roi x0,y0,x1,y1] [--threshold 8] [--max-mean 0.002]
  still_diff.py base_dir/ cand_dir/ [...]
Exit 1 when --max-mean is given and any image exceeds it, or when a folder
pair matched no files. Needs Pillow and NumPy.
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def load(path: Path, roi: tuple[int, int, int, int] | None) -> np.ndarray:
    a = np.asarray(Image.open(path).convert("RGB"), dtype=np.float64)
    if roi:
        x0, y0, x1, y1 = roi
        a = a[y0:y1, x0:x1]
    return a


def compare(a: np.ndarray, b: np.ndarray, threshold: float) -> dict:
    if a.shape != b.shape:
        raise ValueError(f"size differs: {a.shape} vs {b.shape}")
    d = b - a
    ad = np.abs(d)
    mse = float(np.mean(d * d))
    per_pixel = ad.max(axis=2)
    return {
        "mean_signed": float(np.mean(d)),
        "mean_abs": float(np.mean(ad)),
        "p95_abs": float(np.percentile(ad, 95)),
        "max_abs": float(ad.max()),
        "psnr_db": math.inf if mse == 0 else 10 * math.log10(255.0 ** 2 / mse),
        "changed_px": int(np.count_nonzero(per_pixel > threshold)),
        "pixels": int(per_pixel.size),
    }


def pairs(base: Path, cand: Path) -> list[tuple[str, Path, Path]]:
    if base.is_dir() and cand.is_dir():
        names = sorted(p.name for p in base.glob("*.png") if (cand / p.name).exists())
        return [(n, base / n, cand / n) for n in names]
    return [(cand.name, base, cand)]


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("base", type=Path)
    ap.add_argument("cand", type=Path)
    ap.add_argument("--roi", help="x0,y0,x1,y1")
    ap.add_argument("--threshold", type=float, default=8.0, help="count pixels changed by more than this (0-255)")
    ap.add_argument("--max-mean", type=float, help="fail when mean abs difference exceeds this")
    args = ap.parse_args(argv)
    roi = tuple(int(v) for v in args.roi.split(",")) if args.roi else None

    todo = pairs(args.base, args.cand)
    if not todo:
        print("STILL_DIFF FAIL no matching PNG names")
        return 1
    worst = 0.0
    for name, pa, pb in todo:
        r = compare(load(pa, roi), load(pb, roi), args.threshold)
        worst = max(worst, r["mean_abs"])
        psnr = "inf" if math.isinf(r["psnr_db"]) else f"{r['psnr_db']:.1f}"
        print(f"{name}: mean {r['mean_signed']:+.4f} abs {r['mean_abs']:.4f} p95 {r['p95_abs']:.1f} "
              f"max {r['max_abs']:.0f} psnr {psnr} dB changed>{args.threshold:g} {r['changed_px']}/{r['pixels']}")
    if args.max_mean is not None and worst > args.max_mean:
        print(f"STILL_DIFF FAIL worst mean abs {worst:.4f} > {args.max_mean}")
        return 1
    print(f"STILL_DIFF OK {len(todo)} image(s), worst mean abs {worst:.4f}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
