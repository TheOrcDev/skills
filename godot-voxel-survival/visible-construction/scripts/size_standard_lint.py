#!/usr/bin/env python3
"""Size-standard lint for building parts: every door, stair, use point and
furniture slot must fit every body in the game, forever (sockets never change
after release).

Usage:
  size_standard_lint.py <parts dir or part .json files...>
Prints `LINT OK <n> parts` or one `LINT ERROR <part>: <problem>` per problem;
exits 0 or 1 (2 when it found no parts: a lint that checked nothing fails).

Part JSON fields read (see references/data.md): doors[{w,h,pos,rot_y}],
stairs[{straight,width_m,rise_m,going_m,landing_depth_m,headroom_m}],
use_points[{h}], keep[{x,z,w,d,y}], slots[{w,d,y,pos,alts}].
Keep zones and slots are axis-aligned rectangles in the part's own space.

Edit the constants for your game. These are Long Thaw's.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

DOOR_W_M = 1.4
DOOR_H_M = 2.6
STAIR_MIN_WIDTH_M = 1.4
STAIR_MAX_RISE_M = 0.25
STAIR_MIN_GOING_M = 0.35
STAIR_MIN_LANDING_M = 2.0
STAIR_MIN_HEADROOM_M = 2.6
USE_POINT_MIN_M = 0.6
USE_POINT_MAX_M = 1.1
DOOR_KEEP_MIN_W_M = 1.4
DOOR_KEEP_MIN_D_M = 1.5
DOOR_KEEP_MAX_DIST_M = 1.5
SAME_STOREY_M = 2.5
TOL = 0.001


def rect(cx: float, cz: float, w: float, d: float) -> tuple[float, float, float, float]:
    return (cx - w / 2, cz - d / 2, cx + w / 2, cz + d / 2)


def overlap(a, b) -> bool:
    # Touching edges are allowed; a positive-area overlap is not.
    return a[0] < b[2] - TOL and b[0] < a[2] - TOL and a[1] < b[3] - TOL and b[1] < a[3] - TOL


def lint_part(name: str, p: dict) -> list[str]:
    errs: list[str] = []
    keeps = [(k, rect(k["x"], k["z"], k["w"], k["d"])) for k in p.get("keep", [])]

    for door in p.get("doors", []):
        w, h = door.get("w"), door.get("h")
        if w is None or h is None or abs(w - DOOR_W_M) > TOL or abs(h - DOOR_H_M) > TOL:
            errs.append(f"door {door.get('id', '?')} is {w} x {h} m, must be exactly {DOOR_W_M} x {DOOR_H_M}")
        dx, dy, dz = door.get("pos", [0, 0, 0])
        ok = any(
            k["w"] + TOL >= DOOR_KEEP_MIN_W_M and k["d"] + TOL >= DOOR_KEEP_MIN_D_M
            and abs(k.get("y", 0) - dy) <= TOL
            and ((k["x"] - dx) ** 2 + (k["z"] - dz) ** 2) ** 0.5 <= DOOR_KEEP_MAX_DIST_M + k["d"] / 2
            for k, _ in keeps
        )
        if not ok:
            errs.append(f"door {door.get('id', '?')} has no keep zone of at least {DOOR_KEEP_MIN_W_M} x {DOOR_KEEP_MIN_D_M} m in front of it")

    for s in p.get("stairs", []):
        sid = s.get("id", "?")
        if not s.get("straight", False):
            errs.append(f"stair {sid} is not straight (four-legged bodies cannot turn on a spiral)")
        checks = [
            ("width_m", s.get("width_m", 0) + TOL >= STAIR_MIN_WIDTH_M, f">= {STAIR_MIN_WIDTH_M}"),
            ("rise_m", s.get("rise_m", 99) <= STAIR_MAX_RISE_M + TOL, f"<= {STAIR_MAX_RISE_M}"),
            ("going_m", s.get("going_m", 0) + TOL >= STAIR_MIN_GOING_M, f">= {STAIR_MIN_GOING_M}"),
            ("landing_depth_m", s.get("landing_depth_m", 0) + TOL >= STAIR_MIN_LANDING_M, f">= {STAIR_MIN_LANDING_M}"),
            ("headroom_m", s.get("headroom_m", 0) + TOL >= STAIR_MIN_HEADROOM_M, f">= {STAIR_MIN_HEADROOM_M}"),
        ]
        for key, ok, want in checks:
            if not ok:
                errs.append(f"stair {sid} {key}={s.get(key)} must be {want}")

    for u in p.get("use_points", []):
        h = u.get("h")
        if h is None or not (USE_POINT_MIN_M - TOL <= h <= USE_POINT_MAX_M + TOL):
            errs.append(f"use point {u.get('id', '?')} at {h} m, must be {USE_POINT_MIN_M}-{USE_POINT_MAX_M} m")

    for slot in p.get("slots", []):
        positions = [slot["pos"]] + list(slot.get("alts", []))
        for i, (sx, sy, sz) in enumerate(positions):
            r = rect(sx, sz, slot["w"], slot["d"])
            for k, kr in keeps:
                if abs(k.get("y", 0) - sy) <= SAME_STOREY_M and overlap(r, kr):
                    where = "its main position" if i == 0 else f"alternative {i}"
                    errs.append(f"slot {slot.get('id', '?')} at {where} overlaps keep zone {k.get('id', '?')}")
    return [f"{name}: {e}" for e in errs]


def main(argv: list[str]) -> int:
    files: list[Path] = []
    for a in argv:
        p = Path(a)
        files += sorted(p.glob("*.json")) if p.is_dir() else [p]
    if not files:
        print("LINT ERROR no part files found (a lint that checked nothing fails)")
        return 2
    errs: list[str] = []
    for f in files:
        try:
            part = json.loads(f.read_text())
        except (OSError, json.JSONDecodeError) as e:
            errs.append(f"{f.name}: cannot read: {e}")
            continue
        errs += lint_part(part.get("id", f.stem), part)
    for e in errs:
        print("LINT ERROR " + e)
    if errs:
        return 1
    print(f"LINT OK {len(files)} parts")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
