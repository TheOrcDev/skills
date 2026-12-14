#!/usr/bin/env python3
"""Tests for scripts/glb_rest_audit.py on GLBs built in memory.
Run: python3 -m unittest discover -s tests -v"""
from __future__ import annotations

import importlib.util
import json
import math
import struct
import tempfile
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location(
    "glb_rest_audit", Path(__file__).resolve().parent.parent / "scripts" / "glb_rest_audit.py")
ra = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ra)


def axis_q(axis: tuple[float, float, float], deg: float) -> tuple[float, float, float, float]:
    h = math.radians(deg) / 2
    s = math.sin(h)
    return (axis[0] * s, axis[1] * s, axis[2] * s, math.cos(h))


def build_glb(path: Path, bones: dict[str, tuple[tuple, list[tuple]]], cubic: bool = False) -> None:
    """bones: name -> (rest quaternion, [key quaternions]); one animation, 1/30 s keys.
    cubic: write CUBICSPLINE samplers (zero tangents around each value)."""
    blob = bytearray()
    js = {"asset": {"version": "2.0"}, "nodes": [], "accessors": [], "bufferViews": [],
          "animations": [{"name": "clip", "channels": [], "samplers": []}]}

    def add(values: list[float], kind: str) -> int:
        while len(blob) % 4:
            blob.append(0)
        off = len(blob)
        blob.extend(struct.pack("<" + "f" * len(values), *values))
        js["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(values) * 4})
        n = {"SCALAR": 1, "VEC4": 4}[kind]
        js["accessors"].append({"bufferView": len(js["bufferViews"]) - 1, "componentType": 5126,
                                "count": len(values) // n, "type": kind})
        return len(js["accessors"]) - 1

    for i, (name, (rest, keys)) in enumerate(bones.items()):
        js["nodes"].append({"name": name, "rotation": list(rest)})
        t = add([k / 30 for k in range(len(keys))], "SCALAR")
        zero = (0.0, 0.0, 0.0, 0.0)
        out = [c for k in keys for c in ((*zero, *k, *zero) if cubic else k)]
        q = add(out, "VEC4")
        anim = js["animations"][0]
        anim["samplers"].append({"input": t, "output": q, "interpolation": "CUBICSPLINE" if cubic else "LINEAR"})
        anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": i, "path": "rotation"}})
    js["buffers"] = [{"byteLength": len(blob)}]
    jb = json.dumps(js).encode()
    jb += b" " * (-len(jb) % 4)
    blob += b"\x00" * (-len(blob) % 4)
    total = 12 + 8 + len(jb) + 8 + len(blob)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(jb), b"JSON") + jb
                     + struct.pack("<I4s", len(blob), b"BIN\x00") + bytes(blob))


IDENT = (0.0, 0.0, 0.0, 1.0)


class RestAuditTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp())

    def run_audit(self, bones, *extra) -> int:
        p = self.tmp / "t.glb"
        build_glb(p, bones)
        return ra.main([str(p), *extra])

    def test_ordinary_swing_passes(self) -> None:
        keys = [axis_q((0, 1, 0), d) for d in range(0, 91, 10)]
        self.assertEqual(self.run_audit({"arm": (IDENT, keys)}), 0)

    def test_socket_at_half_turn_fails(self) -> None:
        keys = [axis_q((1, 0, 0), 180.0)] * 5
        self.assertEqual(self.run_audit({"prop_hand_r": (IDENT, keys)}), 1)

    def test_just_short_of_the_pole_passes(self) -> None:
        keys = [axis_q((1, 0, 0), 179.7)] * 5
        self.assertEqual(self.run_audit({"prop_hand_r": (IDENT, keys)}), 0)

    def test_passing_through_the_pole_fails(self) -> None:
        keys = [axis_q((1, 0, 0), d) for d in (170, 175, 179, 181, 185)]
        self.assertEqual(self.run_audit({"prop_hand_r": (IDENT, keys)}), 1)

    def test_rest_is_respected(self) -> None:
        # Keys 180 degrees about X look like a pole from identity, but the rest is also 180: no turn.
        rest = axis_q((1, 0, 0), 180.0)
        self.assertEqual(self.run_audit({"flipped_rest": (rest, [rest] * 4)}), 0)
        # And a modest key on a turned rest can be the real pole.
        self.assertEqual(self.run_audit({"turned": (axis_q((1, 0, 0), 90.0), [axis_q((1, 0, 0), -90.0)] * 3)}), 1)

    def test_big_step_gate(self) -> None:
        keys = [axis_q((0, 0, 1), d) for d in (0, 5, 45, 50)]
        self.assertEqual(self.run_audit({"wrist": (IDENT, keys)}, "--max-step-deg", "30"), 1)
        self.assertEqual(self.run_audit({"wrist": (IDENT, keys)}), 0)

    def test_cubic_spline_tangents_are_not_keys(self) -> None:
        # Zero tangents read as keys would look like half turns; only the values count.
        keys = [axis_q((0, 1, 0), d) for d in range(0, 61, 10)]
        p = self.tmp / "cubic.glb"
        build_glb(p, {"arm": (IDENT, keys)}, cubic=True)
        self.assertEqual(ra.main([str(p)]), 0)
        build_glb(p, {"socket": (IDENT, [axis_q((1, 0, 0), 180.0)] * 3)}, cubic=True)
        self.assertEqual(ra.main([str(p)]), 1)

    def test_no_rotation_channels_fails(self) -> None:
        p = self.tmp / "empty.glb"
        build_glb(p, {})
        self.assertEqual(ra.main([str(p)]), 2)


if __name__ == "__main__":
    unittest.main()
