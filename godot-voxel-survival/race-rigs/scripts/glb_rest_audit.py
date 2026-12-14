#!/usr/bin/env python3
"""Audit a GLB's rotation keys against each bone's rest, the way Godot blends.

Godot's AnimationMixer blends a bone from its REST: each clip contributes
(rest^-1 * key) raised to its weight, the short way round. A key exactly half
a turn from rest has no short way: the arc flips between frames and a
part-weighted blend whips the bone (and anything on it) round. Long Thaw's
spade whipped 473 degrees in a 0.25 s fade-in from a socket keyed at 180.

Per animation and bone this reports:
  rest_max   the largest angle from rest over all keys (0..180)
  pole       keys within --pole-deg of 180
  through    consecutive keys whose rest-relative rotation crosses 180
  step_max   the largest turn between consecutive keys
  flips      consecutive raw keys stored in opposite hemispheres (dot < 0)

Exit 1 when any bone has a pole key or passes through the pole, or when
--max-step-deg is given and exceeded; exit 2 when the file has no rotation
channels (an audit that checked nothing fails). Standard library only.

Usage: glb_rest_audit.py model.glb [--pole-deg 0.15] [--max-step-deg 30] [--anim NAME]
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

COMPONENT = {5126: ("f", 4), 5123: ("H", 2), 5121: ("B", 1), 5122: ("h", 2), 5120: ("b", 1)}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read_glb(path: Path) -> tuple[dict, bytes]:
    data = path.read_bytes()
    magic, version, _length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"{path}: not a glTF 2 binary")
    off, js, binary = 12, None, b""
    while off < len(data):
        clen, ctype = struct.unpack_from("<I4s", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == b"JSON":
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == b"BIN\x00":
            binary = chunk
        off += 8 + clen
    if js is None:
        raise ValueError(f"{path}: no JSON chunk")
    return js, binary


def accessor(js: dict, binary: bytes, index: int) -> list[tuple[float, ...]]:
    acc = js["accessors"][index]
    view = js["bufferViews"][acc["bufferView"]]
    fmt, size = COMPONENT[acc["componentType"]]
    n = WIDTH[acc["type"]]
    stride = view.get("byteStride") or size * n
    base = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    out = []
    for i in range(acc["count"]):
        vals = struct.unpack_from("<" + fmt * n, binary, base + i * stride)
        if acc.get("normalized") and fmt != "f":
            scale = {"H": 65535.0, "B": 255.0, "h": 32767.0, "b": 127.0}[fmt]
            vals = tuple(max(v / scale, -1.0) for v in vals)
        out.append(tuple(float(v) for v in vals))
    return out


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by,
            aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw,
            aw * bw - ax * bx - ay * by - az * bz)


def qinv(q):
    x, y, z, w = q
    n = x * x + y * y + z * z + w * w
    return (-x / n, -y / n, -z / n, w / n)


def qdot(a, b):
    return sum(i * j for i, j in zip(a, b))


def angle_deg(w: float) -> float:
    return math.degrees(2.0 * math.acos(min(1.0, abs(w))))


def audit(js: dict, binary: bytes, pole_deg: float, only: str | None) -> list[dict]:
    nodes = js.get("nodes", [])
    rows = []
    for ai, anim in enumerate(js.get("animations", [])):
        name = anim.get("name", f"anim{ai}")
        if only and name != only:
            continue
        for ch in anim.get("channels", []):
            tgt = ch.get("target", {})
            if tgt.get("path") != "rotation" or "node" not in tgt:
                continue
            node = nodes[tgt["node"]]
            rest = tuple(node.get("rotation", (0.0, 0.0, 0.0, 1.0)))
            sampler = anim["samplers"][ch["sampler"]]
            keys = accessor(js, binary, sampler["output"])
            if sampler.get("interpolation") == "CUBICSPLINE":
                keys = keys[1::3]   # (in-tangent, value, out-tangent) per key: keep the values
            inv = qinv(rest)
            rel = [qmul(inv, k) for k in keys]
            rest_angles = [angle_deg(r[3]) for r in rel]
            pole = sum(1 for a in rest_angles if a >= 180.0 - pole_deg)
            through = flips = 0
            step_max = 0.0
            for a, b, ra, rb in zip(keys, keys[1:], rel, rel[1:]):
                if qdot(a, b) < 0:
                    flips += 1
                # Put b in a's hemisphere, as interpolation does; then the rest-relative
                # w changing sign means the path between the keys crosses half a turn.
                sb = 1.0 if qdot(ra, rb) >= 0 else -1.0
                if ra[3] * rb[3] * sb < 0:
                    through += 1
                step_max = max(step_max, angle_deg(abs(qdot(a, b))))
            rows.append({"anim": name, "bone": node.get("name", f"node{tgt['node']}"),
                         "keys": len(keys), "rest_max": max(rest_angles) if rest_angles else 0.0,
                         "pole": pole, "through": through, "step_max": step_max, "flips": flips})
    return rows


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("glb", type=Path)
    ap.add_argument("--pole-deg", type=float, default=0.15)
    ap.add_argument("--max-step-deg", type=float)
    ap.add_argument("--anim")
    args = ap.parse_args(argv)
    js, binary = read_glb(args.glb)
    rows = audit(js, binary, args.pole_deg, args.anim)
    if not rows:
        print("REST_AUDIT FAIL no rotation channels found")
        return 2
    bad = []
    for r in sorted(rows, key=lambda r: -r["rest_max"]):
        tag = ""
        if r["pole"] or r["through"]:
            tag = "  <- POLE"
            bad.append(r)
        elif args.max_step_deg is not None and r["step_max"] > args.max_step_deg:
            tag = "  <- STEP"
            bad.append(r)
        print(f"{r['anim']}/{r['bone']}: rest_max {r['rest_max']:.3f} pole {r['pole']} through {r['through']} "
              f"step_max {r['step_max']:.2f} flips {r['flips']} keys {r['keys']}{tag}")
    if bad:
        print(f"REST_AUDIT FAIL {len(bad)} channel(s)")
        return 1
    print(f"REST_AUDIT PASS {len(rows)} channel(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
