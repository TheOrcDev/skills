#!/usr/bin/env python3
"""tools/lint_content.py - project invariants an agent can break without
noticing. A starter: add a check every time a review finds a new one.

Checks:
  - project.godot pins Jolt, physics interpolation, physics on the main
    thread, the rendering method and the main scene (an agent-written
    project file silently got the old physics engine: Jolt is only the
    default for projects the 4.6+ editor creates)
  - every content JSON file parses
  - no `static var` outside `@tool` scripts
  - the platform SDK (Steam) is named in one transport file only, so a
    dedicated-server export never packs it

Usage: tools/lint_content.py [--root <repo>]
Prints `LINT ERROR <file>: <problem>` lines and `lint_content: OK (<n> checks)`;
exits 0 or 1.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

REQUIRED = {
    "physics/3d/physics_engine": '"Jolt Physics"',
    "physics/common/physics_interpolation": "true",
    "physics/3d/run_on_separate_thread": "false",
}
STEAM_FILE = "src/net/steam_transport.gd"     # the one file allowed to name Steam classes


def project_settings(text: str) -> dict[str, str]:
    out, section = {}, ""
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
        elif "=" in line and not line.startswith(";"):
            k, v = line.split("=", 1)
            out[f"{section}/{k.strip()}"] = v.strip()
    return out


def lint(root: Path) -> tuple[list[str], int]:
    errs: list[str] = []
    checks = 0
    game = root / "game"
    proj = game / "project.godot"
    if not proj.exists():
        return [f"{proj}: missing"], 1
    s = project_settings(proj.read_text())
    for key, want in REQUIRED.items():
        checks += 1
        got = s.get(key)
        # run_on_separate_thread defaults to false: absent is fine for that one.
        if got != want and not (got is None and want == "false"):
            errs.append(f"project.godot: {key} is {got!r}, must be {want}")
    for key in ("rendering/renderer/rendering_method", "application/run/main_scene"):
        checks += 1
        if key not in s:
            errs.append(f"project.godot: {key} is not pinned")

    for p in sorted(game.rglob("*.json")):
        if ".godot" in p.parts:
            continue
        checks += 1
        try:
            json.loads(p.read_text())
        except (OSError, ValueError) as e:
            errs.append(f"{p.relative_to(root)}: does not parse: {e}")

    for p in sorted(game.rglob("*.gd")):
        if ".godot" in p.parts or "addons" in p.parts:
            continue
        checks += 1
        text = p.read_text(errors="replace")
        rel = p.relative_to(game).as_posix()
        if re.search(r"^\s*static\s+var\b", text, re.M) and not re.search(r"^@tool\b", text, re.M):
            errs.append(f"{rel}: static var outside an @tool script")
        if rel != STEAM_FILE and re.search(r"\bSteam(MultiplayerPeer)?\b\s*[.(]|SteamMultiplayerPeer", text):
            errs.append(f"{rel}: names Steam classes; only {STEAM_FILE} may")
    return errs, checks


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    args = ap.parse_args(argv)
    errs, checks = lint(args.root)
    for e in errs:
        print("LINT ERROR " + e)
    if errs:
        return 1
    print(f"lint_content: OK ({checks} checks)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
