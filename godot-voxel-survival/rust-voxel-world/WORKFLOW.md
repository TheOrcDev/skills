# rust-voxel-world workflow

Run from the repository root. `<crate>` is the bridge crate, `<lib>` the
library name in the `.gdextension` file.

## 0. Pins and layout

| Pin | Why |
|---|---|
| Godot `4.7.x` and the matching gdext `api-4-7` feature | gdext is built against one API; a Godot upgrade waits for a milestone boundary and a passing load test |
| `=x.y.z` for gdext, `transvoxel`, the noise crate (with `libm`), `xxhash-rust`, `rusqlite` (bundled), `zstd`, `rayon` | a changed dependency moves hashes silently |
| `rust/clippy.toml` from [templates/clippy.toml](templates/clippy.toml) | bans the float calls that break parity |
| `rust/.cargo/config.toml` from [templates/cargo-config.toml](templates/cargo-config.toml) | linker flags only, never float semantics |

Crates: `core`, `voxel`, `save` (no Godot), `bridge` (the only `cdylib`).
`profile.dev`: `opt-level = 1`, `debug = "line-tables-only"` (the debug `.so`
stays near 20 MB, not 200 MB), and `opt-level = 3` for the mesher and noise
crates, which are hot even in tests.

## 1. The spike (two days, stop or go)

Do these in order on the Linux build box, each with a printed PASS line and a
board `FACT`:

1. **Extension loads.** The bridge builds with clang plus mold; Godot loads it
   in the editor and headless; one `VoxelWorld` generates, meshes and uploads
   one chunk. Print class availability, mesh ms, triangle count, chunk hash,
   trimesh build ms, pool size, then `GATE1 PASS`. (Long Thaw: 3,702
   triangles in 4.5 ms, trimesh 0.10 ms.)
2. **The headless server export carries the extension.** Export with the
   client-only addons still in the project (so an exclusion bug cannot hide),
   boot with no display, apply 10 ops, save, reload, compare hashes, then
   `kill -TERM`: it must print save and exit 0.
3. **Parity on every leg** (section 3).
4. **Jolt on the voxel collider.** In the exported release client: a
   `CharacterBody3D` capsule walks streamed chunks while 10 digs land every
   0.15 s; no frame over 50 ms, dig-to-collider-swap logged, never inside
   solid.

If gate 1 or 3 fails after a day of fixing, switch to the named fallback (an
off-the-shelf voxel addon with a determinism patch and CPU-only generation).

## 2. Build

```sh
tools/build_ext.sh            # debug .so for the editor and GUT
tools/build_ext.sh --release  # release .so for exports
tools/build_ext.sh --both
```

[templates/build_ext.sh](templates/build_ext.sh) runs cargo from `rust/`,
refuses `target-cpu` and `fast-math` in `RUSTFLAGS`, turns hyphens in the
crate name into underscores (as cargo does for the library file), writes
`game/bin/<platform>/lib<LIB_NAME>.<platform>[.<arch>].<debug|release>.<ext>`,
copies to a temp name and renames, and wraps cargo in `tools/heavy.sh`.
[templates/world.gdextension](templates/world.gdextension) lists exactly those
paths, and the [deploy-builds Dockerfile](../deploy-builds/templates/Dockerfile)
puts the server's library at the same Linux path: keep all three in step.

Export order, always: `build_ext.sh --release`, `godot --headless --import`,
then `--export-release` (the setup skill's `tools/export.sh` does all three).

## 3. Parity

```sh
(cd rust && cargo test -p voxel --test parity)            # debug leg
(cd rust && cargo test -p voxel --test parity --release)  # release leg
tools/godot.sh --headless -s res://addons/gut/gut_cmdln.gd -gtest=res://test/test_parity.gd -gexit   # editor leg
build/export/server/<game>-server --headless --world-parity     # exported server leg: PARITY PASS, exit 0
# second architecture (an ARM Mac, or a CI runner): cargo test -p voxel --test parity --release
```

The fixture format and both test sides are in
[references/parity.md](references/parity.md). When a hash moves:

- **On purpose:** bump `GENERATOR_VERSION` or `EDIT_OP_VERSION`, add the new
  golden digest, empty the pins, run the test to print the new table, paste
  it, post a `CONTRACT` line with the old and new digest, and get the second
  architecture leg run before anyone depends on it.
- **By accident:** stop. Bisect in this order: build flags, a `std` float
  call, a signed zero, a `HashMap` iteration order, a dependency bump.

Every re-pin costs a second-architecture run; that is why a CI runner on the
other architecture pays for itself early.

## 4. Per change

1. `CLAIM` shared files; `CONTRACT` for any change to `core` types, the op
   byte layout or the bridge API, and wait for ACKs.
2. `(cd rust && cargo clippy --workspace --all-targets -- -D warnings)` then
   `cargo test` for the touched crates.
3. Section 3 if any hash moved.
4. `tools/build_ext.sh --both`, then `tools/test.sh` (cargo, headless import,
   GUT with the bridge and streamer suites, content lint: material catalogue
   equals the game's JSON, Jolt set, no VRAM-compressed textures where the
   web build needs lossless ones).
5. For streaming, upload, remesh or save changes: the world scenarios in the
   exported client (section 5), through the capture script, under the
   exclusive GPU lock.
6. Look at the stills at full size.
7. Other-model review; one regression test per finding.

## 5. The world scenarios

All run in the exported release client in a real-GPU window. Generic names:

| Scenario | Proves | Pass shape |
|---|---|---|
| `collider` | capsule on streamed chunks; 10 digs every 0.15 s with async remesh and collider swap | 0 frames over 50 ms; dig-to-swap ms; never inside solid; floor contact share |
| `flythrough` | 2 km at 12 m/s after a 5 s warm-up over the LOD rings | p50, p99, max, stddev; hole frames in flight = 0; uploads, retires, LOD histogram |
| `remesh` | 10 digs on a true 2x2x2 chunk corner | all 8 chunks dirtied; each dig's blocks and colliders uploaded within 100 ms; dig count > 0 |
| `twoview` | a local walker while a remote player 120 m away digs every 0.25 s and harvests every 1 s | remote edits remeshed within 250 ms; harvested trees gone; joiner digest = host digest; batches > 0 |
| `fullscene` | host plus an in-process client digging, LOD rings, colliders, foliage, water, day and night, a building, autosaves, a fixed-length looping walk | 0 frames over 50 ms; dig shows within 100 ms with samples > 0; a per-frame probe CSV splitting net, streamer, scatter, physics, render CPU and GPU; the 5 slowest rows copied into `metrics.json` |
| `--world-parity` | the fixture on the exported server | `PARITY PASS`, exit 0 |

Opt-in probes (a per-frame CSV, a pool on/off switch for A/B) read only user
args, so a default run pays nothing.

Integrated-GPU numbers are regression checks. Speed claims come from the
speed machine: one script there checks the tools, builds both libraries,
imports, exports, signs, fails early on LFS pointer files, runs each scenario
with vsync off and a wall-clock cap, and prints the frame lines. Two traps
found there: a high-DPI window at 1920x1080 renders four times the pixels
(set `display/window/dpi/allow_hidpi=false` for perf presets), and run length
must be fixed in seconds, not frames.

## 6. Saves

- `save_dirty_async` hands a copy-on-write snapshot and the ops since the last
  save to a saver thread with its own connection; `poll_save()` returns
  0 idle, 1 running, 2 ok, -1 failed, each result once.
- Compaction at 64 tail ops per chunk; old-version chunks are force-compacted.
- Every few minutes on the host, on SIGTERM, and on the last player leaving.
- Test: a committed schema-1 save file loads to a pinned digest; a newer
  schema or edit-op version is refused with a message, not a crash.

## 7. Late join

Host sends the seed and versions, then `export_chunk_delta` for edited chunks
near the joiner, nearest first, a few per frame; the joiner imports each and
applies the buffered live ops in one batch; both print `world_digest_hex` and
the QA check compares them. The protocol side is in
[coop-netcode](../coop-netcode/SKILL.md).
