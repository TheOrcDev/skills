#!/usr/bin/env python3
"""Summarise a capture's frame times and judge them against a frame-time guard.

Input: a CSV or text file with one frame time in milliseconds per row (the
first numeric column is used; a header row is skipped), as written by the QA
harness template's frame_times.csv.

Prints one JSON object (the same keys as metrics.json) and a final line
`FRAMES PASS ...` or `FRAMES FAIL <reasons>`; exits 0 or 1.

Usage:
  frame_stats.py build/capture/<scenario>/frame_times.csv
  frame_stats.py times.csv --p99=25 --max=50 --skip=60
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path


def percentile(sorted_ms: list[float], q: float) -> float:
    if not sorted_ms:
        return 0.0
    i = q * (len(sorted_ms) - 1)
    lo, hi = math.floor(i), math.ceil(i)
    return sorted_ms[lo] + (sorted_ms[hi] - sorted_ms[lo]) * (i - lo)


def read_ms(path: Path) -> list[float]:
    out: list[float] = []
    for line in path.read_text().splitlines():
        for cell in line.replace(";", ",").split(","):
            try:
                out.append(float(cell))
                break
            except ValueError:
                continue
    return out


def stats(ms: list[float]) -> dict:
    s = sorted(ms)
    n = len(s)
    if n == 0:
        return {"frame_count": 0}
    mean = sum(s) / n
    p50 = percentile(s, 0.50)
    return {
        "frame_count": n,
        "mean_ms": round(mean, 3),
        "p50_ms": round(p50, 3),
        "p95_ms": round(percentile(s, 0.95), 3),
        "p99_ms": round(percentile(s, 0.99), 3),
        "max_ms": round(s[-1], 3),
        "stddev_ms": round(math.sqrt(sum((v - mean) ** 2 for v in s) / n), 3),
        "over_1_5x_median_count": sum(1 for v in s if v > 1.5 * p50),
        "over_50ms_count": sum(1 for v in s if v > 50.0),
    }


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("csv", type=Path)
    ap.add_argument("--skip", type=int, default=0, help="drop the first N frames (warm-up)")
    ap.add_argument("--p99", type=float, default=25.0, help="p99 ceiling in ms (default 25)")
    ap.add_argument("--max", type=float, default=50.0, help="no frame above this many ms (default 50)")
    ap.add_argument("--min-frames", type=int, default=60)
    args = ap.parse_args(argv)

    ms = read_ms(args.csv)[args.skip:]
    st = stats(ms)
    print(json.dumps(st, indent=2))
    fails = []
    if st["frame_count"] < args.min_frames:
        fails.append(f"only {st['frame_count']} frames (< {args.min_frames})")
    else:
        if st["p99_ms"] > args.p99:
            fails.append(f"p99 {st['p99_ms']} ms > {args.p99}")
        if st["max_ms"] > args.max:
            fails.append(f"max {st['max_ms']} ms > {args.max} ({st['over_50ms_count']} frames over 50 ms)")
    if fails:
        print("FRAMES FAIL " + "; ".join(fails))
        return 1
    print(f"FRAMES PASS p50={st['p50_ms']} p99={st['p99_ms']} max={st['max_ms']} n={st['frame_count']}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
