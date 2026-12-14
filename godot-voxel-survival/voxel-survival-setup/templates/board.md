# Board - <project>

Append-only coordination board for every lane. One UTC line per entry. Never
edit or delete an old line: correct it with a new one. Pull with
`git pull --rebase` right before you append, and push the board line on its
own commit, so two lanes never fight over the same hunk for long.

## 1. Machine facts

Checked once, by the repo lane, read-only. Update with a new FACT line in the
log, not by editing this table.

| Check | Status | Details |
|---|---|---|
| OS / kernel | | |
| CPU / RAM | | |
| GPU and driver | | Integrated or discrete? Real Vulkan or a software rasteriser? |
| Display for captures | | Real window, private headless compositor, or none |
| Disk free | | Alert threshold: 40 GiB |
| Git auth | | HTTPS or SSH, which works |
| Pinned toolchain | | Godot <version> + export templates, Rust, Blender, ffmpeg, git-lfs |

## 2. Locks and rules

- GPU and perf lock: `tools/gpu_lock.sh` on `<lock path>`. `--exclusive` for
  frame-time proofs and real-time films, `--gpu` for Movie Maker footage,
  `tools/heavy.sh` (`--shared`) for CPU-heavy work.
- At most 2 Blender renders at once. Delete old exports in `build/`.
- Push straight to `main` per small slice after `tools/test.sh` is green.
  Stage explicit paths. Never force-push.

## 3. Line kinds

`YYYY-MM-DDTHH:MMZ <lane> <KIND> <text>`

| Kind | When | Example |
|---|---|---|
| `CLAIM` | Before editing a shared file. Commit and push the claim first. | `... G CLAIM project.godot (add the server export preset)` |
| `RELEASE` | When the shared edit is pushed. Say what changed. | `... G RELEASE project.godot (preset.1 "Linux server", dedicated_server=true)` |
| `CONTRACT` | A change other lanes must read: a crate API, a bridge method, a data schema, a skeleton. Say "ack wanted from <lanes>". | `... W CONTRACT bridge: apply_ops(bytes) -> applied seqs; empty on a bad batch. Ack wanted from G.` |
| `ACK` (as NOTE) | The other lane has read it and adapted. | `... G NOTE ACK bridge apply_ops contract` |
| `FACT` | A measured result with its numbers, build and evidence path. Gate passes and failures both. | `... W FACT GATE 5 PASS (exported release client, real GPU): p99 16.2 ms, 0 over 50 ms, dig-to-swap 18 ms. Evidence: build/capture/collider/` |
| `NOTE` | Anything else another lane should know: a request, a trap, a hand-off. | `... R NOTE captures overlapped an unlocked windowed Godot 3 of 3 times; godot.sh now takes the lock` |

## 4. Shared files (claim before editing)

- `game/project.godot`
- `game/export_presets.cfg`
- `rust/Cargo.toml`
- `game/qa/qa_runner.gd` (scenarios themselves are per-lane files)
- `AGENTS.md`, this board's header

## Log

<YYYY-MM-DDTHH:MMZ> R NOTE board created
