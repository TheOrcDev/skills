#!/usr/bin/env python3
"""Tests for scripts/size_standard_lint.py. Each seeded fault must fail alone;
the good part must pass. Run: python3 -m unittest discover -s tests -v"""
from __future__ import annotations

import copy
import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location(
    "size_standard_lint", Path(__file__).resolve().parent.parent / "scripts" / "size_standard_lint.py")
lint = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lint)

GOOD = {
    "id": "shell_6x8",
    "doors": [{"id": "front", "w": 1.4, "h": 2.6, "pos": [0, 0, 4], "rot_y": 0}],
    "keep": [{"id": "front_door", "x": 0, "z": 4.75, "w": 1.6, "d": 1.5, "y": 0},
             {"id": "landing", "x": 1.25, "z": -3.0, "w": 1.5, "d": 2.0, "y": 0}],
    "stairs": [{"id": "main", "straight": True, "width_m": 1.5, "rise_m": 0.25, "going_m": 0.35,
                "landing_depth_m": 2.0, "headroom_m": 2.85}],
    "use_points": [{"id": "hearth", "h": 0.8}],
    "slots": [{"id": "bench", "w": 1.8, "d": 0.6, "y": 0, "pos": [-2, 0, 0], "alts": [[-2, 0, 2]]}],
}


class SizeStandardLintTest(unittest.TestCase):
    def errors(self, part: dict) -> list[str]:
        return lint.lint_part(part["id"], part)

    def seeded(self, mutate) -> list[str]:
        p = copy.deepcopy(GOOD)
        mutate(p)
        return self.errors(p)

    def test_good_part_passes(self) -> None:
        self.assertEqual(self.errors(GOOD), [])

    def test_door_one_centimetre_narrow_fails(self) -> None:
        self.assertTrue(any("door front" in e for e in self.seeded(lambda p: p["doors"][0].update(w=1.39))))

    def test_door_without_keep_zone_fails(self) -> None:
        errs = self.seeded(lambda p: p["keep"].pop(0))
        self.assertTrue(any("no keep zone" in e for e in errs))

    def test_spiral_stair_fails(self) -> None:
        self.assertTrue(self.seeded(lambda p: p["stairs"][0].update(straight=False)))

    def test_rise_just_over_fails(self) -> None:
        self.assertTrue(self.seeded(lambda p: p["stairs"][0].update(rise_m=0.26)))

    def test_short_landing_fails(self) -> None:
        self.assertTrue(self.seeded(lambda p: p["stairs"][0].update(landing_depth_m=1.9)))

    def test_low_headroom_fails(self) -> None:
        self.assertTrue(self.seeded(lambda p: p["stairs"][0].update(headroom_m=2.5)))

    def test_use_point_too_high_fails(self) -> None:
        self.assertTrue(self.seeded(lambda p: p["use_points"][0].update(h=1.2)))

    def test_slot_alternative_blocking_landing_fails(self) -> None:
        errs = self.seeded(lambda p: p["slots"][0]["alts"].append([1.25, 0, -3.0]))
        self.assertTrue(any("alternative 2" in e and "landing" in e for e in errs))

    def test_slot_on_another_storey_is_fine(self) -> None:
        self.assertEqual(self.seeded(lambda p: p["slots"][0]["alts"].append([1.25, 3.0, -3.0])), [])

    def test_empty_input_fails(self) -> None:
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(lint.main([d]), 2)

    def test_cli_on_a_directory(self) -> None:
        with tempfile.TemporaryDirectory() as d:
            Path(d, "shell_6x8.json").write_text(json.dumps(GOOD))
            self.assertEqual(lint.main([d]), 0)
            bad = copy.deepcopy(GOOD)
            bad["doors"][0]["h"] = 2.4
            Path(d, "bad.json").write_text(json.dumps(bad))
            self.assertEqual(lint.main([d]), 1)


if __name__ == "__main__":
    unittest.main()
