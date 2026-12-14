# Godot voxel survival

Fourteen skills for building a co-op voxel survival game with AI agents:
diggable smooth-voxel terrain in Rust, Godot 4.7 for everything else,
playable races with real animation, building with visible construction,
creatures, weather, a dedicated server and a browser build. They come out
of Long Thaw, OrcDev's co-op survival game, built by parallel agent lanes
pushing straight to `main`, with every push reviewed by a different model.

The name says what the skills assume: **Godot** 4.7 as the engine (with a
Rust GDExtension for the world), a **voxel** world you can dig and build on,
and a **survival** game's systems (gathering, carrying, building, night
threats, co-op). Most rules travel further than that: the method, the review
loop, the look, animation and content pipelines apply to any 3D game built by
agents.

Every rule has the failure that set it and, where there was one, the
measurement. That is the point of the collection: the mistakes are already
paid for.

## The production map

Load the skill for the step you are on. Start with `voxel-survival-setup`.

| Step | Skill | What comes out |
|---|---|---|
| 1. Set up | [voxel-survival-setup](voxel-survival-setup/SKILL.md) | Lanes, the board, one `test.sh`, a fair GPU lock, a QA runner and capture script that prove things only in the exported release client |
| 2. Review | [cross-model-review](cross-model-review/SKILL.md) | Every push reviewed by the other model: re-measured, fault-seeded, frame-checked, with numbered findings and re-review rounds |
| 3. The world | [rust-voxel-world](rust-voxel-world/SKILL.md) | Deterministic Rust voxel crates and the gdext bridge: edit ops, Transvoxel LOD, streaming, colliders, saves, parity on every leg |
| 4. Co-op | [coop-netcode](coop-netcode/SKILL.md) | Host-authoritative ENet and WebSocket, a HostGuard, op logs that survive a crash, paced late join |
| 5. Ship it | [deploy-builds](deploy-builds/SKILL.md) | A Docker dedicated server behind a Coolify-style PaaS, and a single-threaded web build with continuous deploy |
| 6. The look | [matte-look](matte-look/SKILL.md) | Texel-snapped matte lighting on both renderers, zero emission, lamps that do not hitch on the web |
| 7. Plants and weather | [foliage-weather](foliage-weather/SKILL.md) | Grass, trees, one synced wind, host weather, lying snow and shelter, under a frame budget |
| 8. Races | [race-rigs](race-rigs/SKILL.md) | One skeleton for every race, proportion and clip gates, the animation lessons (runs, digging, fists), Blender-to-Godot parity |
| 9. Gear | [held-gear](held-gear/SKILL.md) | Sockets, grips, hand IK, carry, and Rule 41: carried gear swings with the gait and never rides like a rail |
| 10. Building | [visible-construction](visible-construction/SKILL.md) | A size standard every body fits, staged prefabs on sockets, flatten and protection, funded pieces lowering into place |
| 11. Creatures | [wildlife-tripo](wildlife-tripo/SKILL.md) | Animals and night monsters from Tripo meshes: rig from landmarks, gait-table motion, readable attack tells |
| 12. Props | [trellis-props](trellis-props/SKILL.md) | TRELLIS.2 on Colab (or Tripo) through one ingest: masks first, raw-master review, band, density, palette, LODs |
| 13. 2D art | [concept-art](concept-art/SKILL.md) | Concepts, turnarounds, model sheets and keyframes from one image model, proven per file |
| 14. Trailer and sound | [trailer-pipeline](trailer-pipeline/SKILL.md) | Keyframes to video clips, music, voice and SFX on a credit ledger, loudness on the shipped files, a sound bank |

A typical order for a new game: 1 and 2 on day one, then the stop-or-go
spike in 3 (the extension loads, the server export carries it, hashes match
everywhere, Jolt walks the voxel collider), then 4, 6 and 8 in parallel
lanes, then 10, 7, 9, 11 and 12 as content lanes, 5 once there is something
to play, 13 whenever an asset needs a reference, 14 near a milestone.

## The stack

| Tool | For | Notes |
|---|---|---|
| Godot 4.7.x + export templates | everything in the game | Forward+ on desktop, Compatibility on the web; Jolt set explicitly |
| Rust (stable) + gdext | the voxel world | clang and mold on Linux; no `target-cpu=native`, no fast-math |
| Blender 4.5 LTS | bodies, clips, ingest | headless, `--factory-startup --python-exit-code 1` |
| GUT | GDScript tests | |
| ffmpeg | captures, contact sheets, page videos | |
| Python 3 with Pillow and NumPy | the bundled scripts and their tests | Pillow for the capture still check, NumPy for still diffs; `uv run --with pillow --with numpy` works without installing |
| git-lfs | art, models, audio | hydrate after every rebase |
| Docker + a Coolify-style PaaS | the dedicated server | any small VM |
| A static host (Vercel in Long Thaw) | the web build | single-threaded export needs no special headers |
| Tripo | creatures, thin props, race bodies | paid; one key holder, hard caps |
| TRELLIS.2 on Colab | chunky props | pinned; compute units budgeted |
| Nano Banana 3 | every 2D image | one model, proven per file |
| Flow and Flow Music | trailer clips and music | |
| ElevenLabs | voices and SFX | reserve-then-settle ledger |
| Two model families for agents | implementation and review | the reviewer is never the author's model |

## Install

```bash
npx skills add TheOrcDev/skills --full-depth --skill voxel-survival-setup
```

Install the others the same way, one name at a time, and keep them side by
side: they link to each other by relative path. The shadcn registry carries
each skill with its rules, workflow, templates and scripts:

```bash
npx shadcn@latest add TheOrcDev/skills/voxel-survival-setup
```

## What is bundled, and tested

| Skill | File | Test |
|---|---|---|
| voxel-survival-setup | `scripts/gpu_lock.sh`, `scripts/heavy.sh` | `tests/test_gpu_lock.py` (fairness, nesting, daemons, dead tickets) |
| voxel-survival-setup | `scripts/frame_stats.py`, `scripts/contact_sheet.sh`, `templates/qa/qa_runner.gd`, `templates/tools/export.sh` | run against synthetic captures, a headless smoke scenario, and a real export of a tiny project |
| voxel-survival-setup | `templates/tools/capture.sh`, `templates/tools/lint_content.py` | `tests/test_capture_wrapper.sh` (stub client: Movie Maker size, fail-closed stills, debug and zero-frame runs), `tests/test_lint_content.py` |
| rust-voxel-world | `templates/clippy.toml`, `templates/build_ext.sh` | clippy checked to fire on `sin`, `mul_add` and `DefaultHasher`; build_ext run on a hyphenated crate |
| coop-netcode | `templates/host_guard.gd` | `tests/test_host_guard.gd` (headless Godot), fails with the finite check removed |
| visible-construction | `templates/protection_volumes.gd`, `scripts/size_standard_lint.py` | `tests/test_protection_volumes.gd` (fails on a mirrored rotation), `tests/test_size_standard_lint.py` |
| matte-look | `scripts/still_diff.py` | `tests/test_still_diff.py` |
| race-rigs | `scripts/glb_rest_audit.py` | `tests/test_glb_rest_audit.py`; also flags the pre-fix work clips of a real race GLB and passes the fixed ones |
| held-gear | `templates/trail_spring.gd` | `tests/test_trail_spring.gd` (lag direction and size, clamps without wind-up, grip pivot, 30 vs 144 fps, resets); fails on a flipped sign, an origin pivot or pitch from linear acceleration |
| trellis-props | `scripts/texture_size.py` | `tests/test_texture_size.py` |
| trailer-pipeline | `scripts/page_video.sh` | `tests/test_page_video.sh` |

Everything else (Dockerfile, compose file, shader sketches) is a template
to adapt: checked, not run end to end here. The capture script has not been
run against a real windowed client here, only against the stub.

## Paths in the commands

Commands in the workflows run from your game repo's root. `tools/...` are
the copies you made from `voxel-survival-setup` (and `build_ext.sh` from
`rust-voxel-world`). `<skills>/<skill>/scripts/...` runs a script straight
from the installed skill (for Claude Code, `<skills>` is `~/.claude/skills`).
GDScript template tests need the skill's `templates/` and `tests/` folders
copied side by side into a Godot project; each test's header shows how.

## Where it came from

Long Thaw, December 2026: four to eight lanes on one Linux box with a small
integrated GPU, over 230 cross-model reviews in six days, and an owner who
sent back every motion that did not look real. The numbers quoted are Long
Thaw's. Its source, art, story and servers are private; these skills
describe the patterns in fresh words and fresh code.
