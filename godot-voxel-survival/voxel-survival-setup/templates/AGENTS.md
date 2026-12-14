# <Project> - agent guide

Read `docs/plan.md` (the plan) and `docs/board.md` (the live coordination log)
before you change anything.

## Lanes and ownership

One lane, one model thread, one set of paths. Never edit another lane's files;
ask on the board.

- **Lane W - world and render:** `rust/**`, `game/bin/`, `game/src/world/`, `game/src/look/`, `tools/build_ext.sh`.
- **Lane G - gameplay and net:** `game/src/sim/`, `game/src/net/`, `game/src/client/`, `game/content/buildings/`, `game/scenes/server.tscn`.
- **Lane C - characters and animation:** `game/src/characters/`, `game/content/races/`, `game/assets/characters/`, `tools/characters/`.
- **Lane R - repo, QA and review:** `docs/board.md`, `docs/review/`, `AGENTS.md`, `tools/{godot,test,capture,gpu_lock,heavy}.sh`, `game/qa/qa_runner.gd`, cross-model reviews of the other lanes.
- Nobody edits `art/` sources or the research docs without an explicit request.

## Git

- Push straight to `main` per small slice. No integration branch, no force-push,
  no history rewrites.
- Stage explicit paths only. Before a push: `git pull --rebase origin main`,
  run `tools/test.sh` (and `cargo test` for touched crates), push only when green.
- Shared files: append a `CLAIM` line to `docs/board.md`, push it, then edit;
  post `RELEASE` when done.
- Contract changes (a crate's public types, the bridge API, a content schema, the
  skeleton): post a `CONTRACT` line and wait for the other lanes' ACK before
  depending on it.

## Machine

- Every windowed Godot run, capture and film goes through `tools/gpu_lock.sh`
  (`tools/godot.sh` does it for you). CPU-heavy work goes through `tools/heavy.sh`.
- Alert below 40 GiB free disk; delete old exports.
- Every source file (`.blend`, textures, specs, scripts) lives in Git or Git LFS,
  never in `/tmp` or on a desktop. Anything shown to the owner rebuilds from
  committed state with one command.

## Godot

- Build nodes in code in `_ready()`; keep `.tscn` files minimal.
- Verify every engine API name against the `--doctool` dump of the pinned
  version before using it. Models remember older APIs.
- Keep `physics/3d/run_on_separate_thread=false` and gdext
  `experimental-threads` off; call the Rust world on the main thread only.
- `game/src/sim/` and `game/src/net/` must run in the dedicated-server export
  with zero rendering nodes.

## Proof

- Visual, animation and performance claims are proved in the EXPORTED RELEASE
  client in a real-GPU window (`tools/capture.sh <scenario>`), never in the
  editor, `--headless`, or a Blender render.
- Lint pass is not acceptance: `candidate -> lint-pass -> exported-visual-review -> owner-accepted`.
- Every push gets a review by a different model than the one that wrote it.
