#!/usr/bin/env python3
"""Tests for scripts/texture_size.py. Run: python3 -m unittest discover -s tests -v"""
from __future__ import annotations

import importlib.util
import math
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location(
    "texture_size", Path(__file__).resolve().parent.parent / "scripts" / "texture_size.py")
ts = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ts)


class TextureSizeTest(unittest.TestCase):
    def test_exact_case(self) -> None:
        # 1 m^2 fully covered at 64 texels/m needs exactly 64 px.
        self.assertEqual(ts.solve(1.0, 1.0, 64)[0], 64)

    def test_lands_within_half_a_step(self) -> None:
        for area in (0.05, 0.3, 1.8, 7.5):
            for frac in (0.4, 0.62, 0.9):
                size, density, err = ts.solve(area, frac, 64)
                self.assertEqual(size % 8, 0)
                per_px = math.sqrt(frac / area)
                self.assertLessEqual(abs(density - 64), 4 * per_px + 1e-9)

    def test_beats_power_of_two(self) -> None:
        # Ideal is ~83 px: 80 is close; the nearest powers of two (64, 128) miss a 15% lint.
        area, frac = 1.0, (83 / 64) ** -2
        size, _, err = ts.solve(area, frac, 64)
        self.assertEqual(size, 80)
        self.assertLess(abs(err), 0.05)
        for p2 in (64, 128):
            self.assertGreater(abs(p2 * math.sqrt(frac / area) - 64) / 64, 0.15)

    def test_clamped_size_fails_the_tolerance(self) -> None:
        self.assertEqual(ts.main(["--area-m2", "400", "--uv-fraction", "0.5", "--texels-per-m", "64"]), 1)
        self.assertEqual(ts.main(["--area-m2", "1", "--uv-fraction", "1", "--texels-per-m", "64"]), 0)

    def test_bad_input(self) -> None:
        self.assertEqual(ts.main(["--area-m2", "0", "--uv-fraction", "0.5", "--texels-per-m", "64"]), 2)


if __name__ == "__main__":
    unittest.main()
