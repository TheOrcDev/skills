# voxel-survival-setup workflow

## 0. Machine check (once, read-only, posted to the board)

| Check | Command | Why |
|---|---|---|
| GPU and driver | `vulkaninfo --summary` | Integrated or discrete; real Vulkan, not llvmpipe. Frame targets assumed a mid-range discrete GPU; a 2-CU integrated one needed 720p proofs |
| Display | `echo $WAYLAND_DISPLAY $DISPLAY` | Real window, or a private headless compositor for unattended captures |
| Disk | `df -h .` | Alert threshold 40 GiB |
| Git auth | `gh auth status`, `ssh -T git@github.com` | Use whichever works for pushes from the build box |
| Toolchain | Godot + export templates, Rust, clang, mold, Blender LTS, git-lfs, ffmpeg, Python 3 with Pillow (and NumPy for still diffs) | Pin exact versions on the board |

## 1. Repo skeleton

```
AGENTS.md                         from templates/AGENTS.md
docs/board.md                     from templates/board.md
docs/review/                      cross-model reviews (one file per review)
docs/plan.md                      the plan; milestones with their proofs
tools/godot.sh                    from templates/tools/godot.sh
tools/test.sh                     from templates/tools/test.sh
tools/export.sh                   from templates/tools/export.sh
tools/capture.sh                  from templates/tools/capture.sh
tools/lint_content.py             from templates/tools/lint_content.py (a starter: grow it)
tools/gpu_lock.sh, tools/heavy.sh from scripts/
tools/frame_stats.py, tools/contact_sheet.sh from scripts/
game/project.godot                Jolt, interpolation, renderer, main scene pinned
game/export_presets.cfg           "Linux client" (and later "Linux server", "Web")
game/addons/gut/                  GUT, for game/test/
game/qa/qa_runner.gd              autoload "QA" (templates/qa/qa_runner.gd)
game/qa/scenarios/smoke.gd        first scenario
rust/                             see rust-voxel-world (tools/build_ext.sh from there)
```

Every tool expects to sit in `tools/` beside the others; all are copies from
this skill. Set the lock path for every agent on the machine
(`GPU_LOCK_PATH`, the same for all worktrees). Make the scripts executable.
Then:

```sh
tools/test.sh                      # == ALL PASSED
tools/godot.sh --headless --import
tools/export.sh "Linux client" build/export/client/<game>.x86_64
tools/capture.sh smoke             # CAPTURE OK ... FRAMES PASS ...
```

Post the result as the first `FACT` (gate: "capture harness live"), with the
GPU name, resolution, p50, p99, max and frames over 50 ms.

## 2. Lanes

Start with four, each with its own worktree and model thread:

| Lane | Owns | Typical first slice |
|---|---|---|
| W world and render | `rust/**`, `game/src/world/`, `game/src/look/` | the gdext spike, parity, the collider gate |
| G gameplay and net | `game/src/sim/`, `game/src/net/`, `game/src/client/`, building content | host guard, server export, camera and controller |
| C characters | `game/src/characters/`, `game/content/races/`, `tools/characters/` | the skeleton contract, one body, walk with foot IK |
| R repo, QA, review | board, reviews, `tools/*.sh`, the QA runner, lint | machine facts, toolchain, harness, every review |

Implementation lanes alternate between two model families, and each lane's
pushes are reviewed by the other family. Later topics (building, wildlife,
weather, physics) get their own narrow lanes. Keep at most about three
worktrees per lane and claim them on the board.

## 3. One slice

```sh
# shared file? claim it first, alone
echo "$(date -u +%FT%RZ) G CLAIM game/project.godot (add the server preset)" >> docs/board.md
git add docs/board.md && git commit -m "board: claim project.godot" && git pull --rebase origin main && git push

# work, staging explicit paths only
git add game/src/sim/foo.gd game/test/test_foo.gd

git lfs checkout                              # whole runtime tree, not just your folder
tools/heavy.sh tools/test.sh                  # == ALL PASSED
tools/capture.sh <scenario>                   # visual or timing change: exported client, exclusive lock

git commit -m "..."
git pull --rebase origin main                 # stop here on a conflict; no ';' after it
tools/heavy.sh tools/test.sh                  # again if the rebase brought anything in
git push origin HEAD:main
git fetch origin && git merge-base --is-ancestor HEAD origin/main && echo landed

echo "$(date -u +%FT%RZ) G FACT $(git rev-parse --short HEAD) <what> <numbers> evidence: build/capture/<scenario>/" >> docs/board.md
# commit + push the board line the same way; then RELEASE if you claimed
```

Board conflict: keep both sides, delete only the three marker lines,
`git diff` must add only your lines, `GIT_EDITOR=true git rebase --continue`.

## 4. Captures

```sh
tools/capture.sh <scenario>                        # export, exclusive lock, run, judge
tools/capture.sh <scenario> --skip-export          # only inside a hold you already took, after an export
tools/capture.sh <scenario> --mode=movie --fps=30  # footage: Movie Maker under --gpu, MP4 + contact sheet
```

The contract a scenario follows is in
[references/capture-contract.md](references/capture-contract.md). Batch
several captures in one hold:

```sh
tools/gpu_lock.sh --exclusive --label batch -- bash -c '
  tools/capture.sh flythrough && tools/capture.sh collider --skip-export && tools/capture.sh build --skip-export'
```

Godot Movie Maker traps:

- It records at the project's viewport size and ignores `--resolution`: set
  the viewport for the run (a temporary `override.cfg`) and remove it after.
- It forces a fixed frame rate: footage only, never timings.
- An exported client hides `--fixed-fps` from scripts; read the frame delta
  instead.
- Encode H.264 `yuv420p` for players that need it; keep a caption-free pass
  of anything that may be shown publicly.

## 5. Look at it

- `tools/contact_sheet.sh build/capture/<scenario>-movie/movie.mp4` and open the
  sheet; open every still at full size.
- For motion: front and side views, a close shot of each tool action, 0.25x
  slow motion for runs, jumps and one work swing.
- Write down what you looked at in the board FACT.

## 6. Hand it to review

The coordinator starts a fresh thread of the other model with the commit
range, the plan section and the evidence paths, not the author's summary. See
[cross-model-review](../cross-model-review/WORKFLOW.md).
