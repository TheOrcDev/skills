---
name: voxel-survival-setup
description: Sets up a Godot 4.7 plus Rust co-op voxel survival project so several AI agent lanes can build it in parallel on one shared machine and push straight to main without breaking each other. Lanes with disjoint paths, an append-only board with CLAIM, RELEASE, CONTRACT, FACT and NOTE lines, one tools/test.sh with per-run isolation, heavy.sh and a fair three-mode GPU lock, and proof only from the exported release client in a real-GPU window (a QA runner, a capture script, frame-time stats, contact sheets). Scripts and templates included. Use when starting a game of this kind, adding a lane, writing test.sh or a QA scenario, when captures are noisy or agents collide on ports, saves, locks or the board, or when the user says "set up the project", "lanes", "board", "GPU lock", "capture", "prove it" or "release build".
---

# voxel-survival-setup

The method that let four to eight agent lanes build Long Thaw (a co-op voxel
survival game: smooth diggable terrain, four races, building, a dedicated
server and a web build) on one Linux box with a small integrated GPU, each
pushing small slices straight to `main`, every push reviewed by a different
model.

Read [RULES.md](RULES.md) first: each rule is a failure that cost a lane a
day. Commands, the slice loop and the capture contract are in
[WORKFLOW.md](WORKFLOW.md) and
[references/capture-contract.md](references/capture-contract.md).

## What this sets up

| Piece | File | Job |
|---|---|---|
| Agent guide | [templates/AGENTS.md](templates/AGENTS.md) | Lanes, git rules, machine rules, Godot rules, the proof rule |
| Board | [templates/board.md](templates/board.md) | Append-only log of claims, contracts and measured facts |
| One test command | [templates/tools/test.sh](templates/tools/test.sh) | Isolated per run; cargo, import, GUT, lint, every gate; `== ALL PASSED` |
| Godot wrapper | [templates/tools/godot.sh](templates/tools/godot.sh) | Pinned binary; takes the right GPU lock for windowed and movie runs |
| GPU lock | [scripts/gpu_lock.sh](scripts/gpu_lock.sh) | `--exclusive`, `--gpu`, `--shared`; FIFO; dead tickets reaped |
| Heavy jobs | [scripts/heavy.sh](scripts/heavy.sh) | Niced CPU work under `--shared` |
| QA runner | [templates/qa/qa_runner.gd](templates/qa/qa_runner.gd) | `--qa=<scenario>` in the exported client; refuses editor and software GPUs |
| Export | [templates/tools/export.sh](templates/tools/export.sh) | Extension, import, export in a fixed order; logs grepped; output only under `build/` |
| Capture | [templates/tools/capture.sh](templates/tools/capture.sh) | Export, lock, run, scan the log, judge frame times and stills; Movie Maker size via a temporary `override.cfg` |
| Content lint | [templates/tools/lint_content.py](templates/tools/lint_content.py) | A starter: Jolt, interpolation, pinned renderer and main scene, JSON parses, no stray `static var` or Steam names |
| Frame stats | [scripts/frame_stats.py](scripts/frame_stats.py) | p50, p99, max, over-50 ms; `FRAMES PASS` or `FRAMES FAIL` |
| Contact sheet | [scripts/contact_sheet.sh](scripts/contact_sheet.sh) | One image of a clip, so every frame gets looked at |

All of `templates/tools/` and `scripts/` go into the game's `tools/` folder
together. Tests (Linux; need `flock`, ffmpeg, Python 3, and `uv` for Pillow):
`python3 -m unittest discover -s tests -v` (the lock and the lint) and
`bash tests/test_capture_wrapper.sh` (capture against a stub client).

## The slice loop

```
CLAIM shared files (push the line)  ->  implement, stage explicit paths
  ->  git lfs checkout  ->  tools/heavy.sh tools/test.sh  (== ALL PASSED)
  ->  tools/capture.sh <scenario> in the exported release client; look at every still
  ->  git pull --rebase (no ';' chaining)  ->  test again if anything moved  ->  push
  ->  confirm the hash is on origin/main  ->  board FACT <hash> <numbers>, RELEASE, CONTRACT
  ->  other-model review  ->  each finding: a new gate + a seeded fault it catches  ->  re-review
```

## Hard gates

1. **Proof is the exported release client in a real-GPU window.** Not the
   editor, not `--headless`, not a Blender render, not Movie Maker for
   timings. The runner refuses the rest.
2. **A gate that measured nothing fails.** Zero samples, a missing metric, an
   empty file list, a skipped phase: all failures. Worst values start at INF.
3. **Every gate ships with a seeded fault it catches,** near the threshold.
4. **If a check exists, `tools/test.sh` runs it.**
5. **Lint pass is not acceptance:** `candidate -> lint-pass -> exported
   visual review -> owner accepted`.
6. **Numbers on the board are measured, with the build, the GPU and the
   evidence path.**

## Do not

- Do not run a windowed Godot, a capture or a film outside the GPU lock, or a
  CPU-heavy job outside `heavy.sh`. Never wrap a windowed run in `heavy.sh`.
- Do not take frame times from a software rasteriser, Xvfb or a busy machine.
- Do not edit another lane's files; send a patch or a board NOTE.
- Do not post a FACT with a hash before the push landed.
- Do not `pkill -f` a shared command name: every worktree runs the same one.
- Do not keep sources in `/tmp` or on a desktop.

The rest of the collection plugs into this loop: start with
[rust-voxel-world](../rust-voxel-world/SKILL.md) for the spike, and
[cross-model-review](../cross-model-review/SKILL.md) for the review half.
Back to [the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
