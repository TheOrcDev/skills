---
name: rust-voxel-world
description: Builds and changes a deterministic smooth-voxel world as plain Rust crates loaded into Godot 4.7 through one gdext extension. Covers the crate split, chunks and fixed-point coordinates, edit ops as sequenced byte records, Transvoxel meshing with crack-free LOD seams, the streamer (priority worker pool, ready buffer, upload budget, mesh pool), Jolt trimesh colliders, SQLite saves with background writes, late join by chunk deltas, and the parity gate that holds hashes identical across debug, release, the editor, the exported server and a second CPU architecture. Use when starting the world engine, adding or changing an edit op, the generator, LOD, streaming, colliders or saves, when hashes stop matching, when a dig hitches or a chunk pops, or when the user says "voxel", "terrain", "chunk", "remesh", "parity" or "gdext".
---

# rust-voxel-world

The world is ours and deterministic: a pure function of a seed plus a log of
edit ops, computed in Rust crates that never see Godot, then meshed and
streamed into the engine through one gdext crate. Every rule here exists so
that two machines, two builds and a save file always agree on every voxel,
and so that digging never costs a frame.

Read [RULES.md](RULES.md) before you change world code: each rule has the
failure that set it. Commands and the spike plan are in
[WORKFLOW.md](WORKFLOW.md). The parity fixture and its test are in
[references/parity.md](references/parity.md), the streamer in
[references/streaming.md](references/streaming.md).

## The shape

```
rust/crates/
  core    ids, fixed-point positions (mm, i32), material ids, edit ops and their byte codec   no Godot
  voxel   samples, generator, pointwise edit maths, Transvoxel meshing, LOD, scatter, hashes  no Godot
  save    SQLite (WAL) store: meta, chunk snapshots, op tails, JSON records, players          no Godot
  bridge  the only cdylib: VoxelWorld (Node), ChunkResult, SaveStore, a signal flag            gdext
game/src/world/
  lod_streamer.gd   select -> request (priority) -> poll -> budgeted upload -> colliders near the player
  mesh_pool.gd      preallocated ArrayMeshes refilled in place
  parity_check.gd   the shared fixture, run in GUT and in the exported server
```

Everything deterministic runs under plain `cargo test` on any machine. The
`core` crate is a contract: changing a type, a material number or the op byte
layout needs a `CONTRACT` line on the board first.

## The loop

```
claim + CONTRACT  ->  change Rust  ->  clippy -D warnings + cargo test (from rust/)
      ->  hashes moved?  on purpose: bump the version, re-pin, CONTRACT, second-arch leg
                         by accident: stop and bisect (flags, libm, -0.0, iteration order)
      ->  build_ext.sh --both  ->  tools/test.sh  ->  capture the world scenario in the exported client
      ->  look at the stills  ->  other-model review  ->  push
```

## Hard gates

1. **Spike before features.** The extension loads in the editor and headless;
   the headless server export carries it; parity holds on every leg; Jolt
   walks the voxel collider through 10 rapid digs with no frame over 50 ms.
   Name the fallback (an off-the-shelf voxel addon with a determinism patch)
   before you start. No feature work until all four pass.
2. **Parity on every leg, every hash change.** One JSON fixture checked by
   cargo debug, cargo release, GUT in the editor binary, the exported
   headless server, and a second CPU architecture.
3. **Versioned maths.** Any change that alters saved or replicated results
   bumps `GENERATOR_VERSION` or `EDIT_OP_VERSION`, keeps the old maths for
   old saves, and adds a golden digest for the new version.
4. **Main thread stays cheap.** Dig to visible remesh and collider swap under
   100 ms (Long Thaw: 18 to 29 ms on an integrated GPU), no frame over 50 ms
   in the streaming and dig scenarios, uploads budgeted by predicted cost.
5. **Untrusted bytes are bounded.** Every network or save decoder caps input
   size, requires exact lengths and refuses unknown format bytes.

## Do not

- Do not let any deterministic crate depend on Godot, use `std` float
  transcendentals, fused multiply-add, `target-cpu=native` or fast-math.
- Do not call `VoxelWorld` or `SaveStore` off the main thread, turn on gdext
  `experimental-threads`, or use rayon's global pool.
- Do not create Godot objects in worker threads; workers make `Vec`s.
- Do not hold the world lock while meshing or the SQLite write lock while
  compressing.
- Do not judge streaming from the editor or a headless run: frame times come
  from the exported release client (see
  [voxel-survival-setup](../voxel-survival-setup/SKILL.md)).

Networking of ops and chunk deltas is in
[coop-netcode](../coop-netcode/SKILL.md). Building pads that flatten and
protect terrain are in [visible-construction](../visible-construction/SKILL.md).
Back to [the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
