#!/usr/bin/env python3
"""Pick a square texture size that lands a mesh on a target texel density.

For a pixel look, every surface must show the same number of texels per
metre. Powers of two double the density per step, which is wider than a
+-15% density lint, so this picks a size in fixed pixel steps (default 8).

density = size * sqrt(uv_fraction / area_m2)
  area_m2      total surface area of the mesh in square metres
  uv_fraction  share of the 0..1 UV square its islands cover (area-weighted)

Usage:
  texture_size.py --area-m2 1.8 --uv-fraction 0.62 --texels-per-m 64 [--step 8 --min 16 --max 1024 --tolerance 0.15]
Prints `SIZE <px> density <texels/m> (<+-error>%)`; exits 1 when even the
best size misses the tolerance (clamped by --min or --max), 2 on bad input.
"""
from __future__ import annotations

import argparse
import math
import sys


def solve(area_m2: float, uv_fraction: float, target: float,
          step: int = 8, lo: int = 16, hi: int = 1024) -> tuple[int, float, float]:
    if not (area_m2 > 0 and 0 < uv_fraction <= 1 and target > 0 and step > 0 and 0 < lo <= hi):
        raise ValueError("area, uv fraction (0..1], target, step and bounds must be positive")
    per_px = math.sqrt(uv_fraction / area_m2)   # texels per metre for each pixel of size
    ideal = target / per_px
    best = None
    for size in range(max(step, (lo // step) * step), hi + 1, step):
        if size < lo:
            continue
        err = abs(size * per_px - target)
        if best is None or err < best[1]:
            best = (size, err)
        if size > ideal and best[0] != size:
            break
    size = best[0]
    density = size * per_px
    return size, density, (density - target) / target


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--area-m2", type=float, required=True)
    ap.add_argument("--uv-fraction", type=float, required=True)
    ap.add_argument("--texels-per-m", type=float, required=True)
    ap.add_argument("--step", type=int, default=8)
    ap.add_argument("--min", type=int, default=16)
    ap.add_argument("--max", type=int, default=1024)
    ap.add_argument("--tolerance", type=float, default=0.15)
    a = ap.parse_args(argv)
    try:
        size, density, err = solve(a.area_m2, a.uv_fraction, a.texels_per_m, a.step, a.min, a.max)
    except ValueError as e:
        print(f"SIZE ERROR {e}")
        return 2
    print(f"SIZE {size} density {density:.1f} ({err:+.1%})")
    return 0 if abs(err) <= a.tolerance else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
