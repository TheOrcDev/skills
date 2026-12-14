#!/usr/bin/env python3
"""Tests for scripts/still_diff.py. Run: python3 -m unittest discover -s tests -v"""
from __future__ import annotations

import importlib.util
import math
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image

SPEC = importlib.util.spec_from_file_location(
    "still_diff", Path(__file__).resolve().parent.parent / "scripts" / "still_diff.py")
sd = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(sd)


class StillDiffTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp())
        rng = np.random.default_rng(1)
        self.base = rng.integers(0, 256, (64, 96, 3), dtype=np.uint8)

    def write(self, name: str, arr: np.ndarray) -> Path:
        p = self.tmp / name
        Image.fromarray(arr).save(p)
        return p

    def test_identical_is_infinite_psnr(self) -> None:
        a = self.write("a.png", self.base)
        r = sd.compare(sd.load(a, None), sd.load(a, None), 8)
        self.assertTrue(math.isinf(r["psnr_db"]))
        self.assertEqual(r["changed_px"], 0)

    def test_brighter_region_is_signed_and_counted(self) -> None:
        b = self.base.copy().astype(np.int16)
        b[10:20, 10:20] = np.clip(b[10:20, 10:20] + 40, 0, 255)
        a = self.write("a.png", self.base)
        c = self.write("c.png", b.astype(np.uint8))
        r = sd.compare(sd.load(a, None), sd.load(c, None), 8)
        self.assertGreater(r["mean_signed"], 0)
        self.assertGreater(r["changed_px"], 50)
        roi = sd.compare(sd.load(a, (40, 40, 90, 60)), sd.load(c, (40, 40, 90, 60)), 8)
        self.assertEqual(roi["changed_px"], 0)

    def test_gate_fails_over_max_mean(self) -> None:
        b = self.base.copy()
        b[0, 0] = 255 - b[0, 0]
        self.write("a.png", self.base)
        self.write("b.png", b)
        self.assertEqual(sd.main([str(self.tmp / "a.png"), str(self.tmp / "b.png"), "--max-mean", "1e-6"]), 1)
        self.assertEqual(sd.main([str(self.tmp / "a.png"), str(self.tmp / "a.png"), "--max-mean", "1e-6"]), 0)

    def test_folders_with_no_common_names_fail(self) -> None:
        d1, d2 = self.tmp / "x", self.tmp / "y"
        d1.mkdir(); d2.mkdir()
        Image.fromarray(self.base).save(d1 / "one.png")
        Image.fromarray(self.base).save(d2 / "two.png")
        self.assertEqual(sd.main([str(d1), str(d2)]), 1)


if __name__ == "__main__":
    unittest.main()
