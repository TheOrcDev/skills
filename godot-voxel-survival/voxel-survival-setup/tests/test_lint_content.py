#!/usr/bin/env python3
"""Tests for templates/tools/lint_content.py: a clean project passes, each
seeded fault fails alone. Run: python3 -m unittest discover -s tests -v"""
from __future__ import annotations

import importlib.util
import shutil
import tempfile
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location(
    "lint_content", Path(__file__).resolve().parent.parent / "templates" / "tools" / "lint_content.py")
lc = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lc)

PROJECT = """config_version=5

[application]

run/main_scene="res://main.tscn"

[physics]

3d/physics_engine="Jolt Physics"
common/physics_interpolation=true

[rendering]

renderer/rendering_method="forward_plus"
"""


class LintContentTest(unittest.TestCase):
    def setUp(self) -> None:
        self.root = Path(tempfile.mkdtemp())
        (self.root / "game/src/net").mkdir(parents=True)
        (self.root / "game/project.godot").write_text(PROJECT)
        (self.root / "game/content.json").write_text('{"ok": true}')
        (self.root / "game/src/net/steam_transport.gd").write_text("var p = SteamMultiplayerPeer.new()\n")
        (self.root / "game/src/tool.gd").write_text("@tool\nstatic var cache := {}\n")

    def tearDown(self) -> None:
        shutil.rmtree(self.root)

    def errors(self) -> list[str]:
        return lc.lint(self.root)[0]

    def test_clean_project_passes(self) -> None:
        self.assertEqual(self.errors(), [])

    def test_default_physics_engine_fails(self) -> None:
        p = self.root / "game/project.godot"
        p.write_text(p.read_text().replace('3d/physics_engine="Jolt Physics"\n', ""))
        self.assertTrue(any("physics_engine" in e for e in self.errors()))

    def test_unpinned_renderer_fails(self) -> None:
        p = self.root / "game/project.godot"
        p.write_text(p.read_text().replace('renderer/rendering_method="forward_plus"\n', ""))
        self.assertTrue(any("rendering_method" in e for e in self.errors()))

    def test_broken_json_fails(self) -> None:
        (self.root / "game/content.json").write_text("{broken")
        self.assertTrue(any("does not parse" in e for e in self.errors()))

    def test_static_var_outside_tool_fails(self) -> None:
        (self.root / "game/src/state.gd").write_text("static var players := {}\n")
        self.assertTrue(any("static var" in e for e in self.errors()))

    def test_steam_outside_its_file_fails(self) -> None:
        (self.root / "game/src/net/session.gd").write_text("var id = Steam.getSteamID()\n")
        self.assertTrue(any("Steam" in e for e in self.errors()))


if __name__ == "__main__":
    unittest.main()
