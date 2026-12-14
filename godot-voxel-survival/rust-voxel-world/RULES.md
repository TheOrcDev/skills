# rust-voxel-world rules

Each rule has its reason and the Long Thaw failure or measurement that set it.
Numbers come from a 16-core desktop CPU with a small integrated GPU (the
regression box) and an Apple M-series Mac (the speed box).

## Determinism and parity

1. **No `-C target-cpu=native`, no fast-math, no `mul_add`, in any profile.**
   Fused multiply-add and CPU-specific code generation change rounding, so
   hashes differ between machines and between debug and release. Enforce it:
   `clippy.toml` `disallowed-methods` bans `f32::mul_add` and `f64::mul_add`,
   and the extension build script refuses to run when `RUSTFLAGS` mentions
   `target-cpu` or `fast-math`. The cross-architecture leg has stayed
   bit-identical (x86_64 against arm64) since day one because of this.
2. **No `std` transcendental float methods in deterministic crates: use
   `libm`.** `f32::sin` and friends call the platform's C maths library,
   which may differ in the last bit between glibc and Apple. `sqrt`, `floor`,
   `round` and the basic operators are IEEE-exact and stay allowed. Ban the
   rest in `clippy.toml` (see [templates/clippy.toml](templates/clippy.toml))
   and build your noise crate with its `libm` feature, not `std`.
3. **Hash fixed canonical bytes with a fixed algorithm, never
   `DefaultHasher`, and map `-0.0` to `+0.0` first.** The default hasher is
   salted per process. Mesh digests held signed zeros in normals; both
   machines happened to agree until a reviewer caught it, and the fix cost
   one more re-pin on every leg.
4. **Quantise round-to-nearest, never truncate.** Truncating the signed
   distance was the upstream determinism bug that ruled out the off-the-shelf
   voxel addon without a patch. Keep a unit test that 0.04 m gives 1 unit,
   not 0.
5. **One parity fixture, every leg.** cargo debug, cargo release, GUT in the
   editor binary, the exported headless server (through a CLI flag, because
   release templates ignore `--script`), and a second CPU architecture.
   Debug against release, the engine-loaded library against `cargo test`,
   and x86 against ARM are separate ways to diverge. The fixture grows: chunk
   hashes, then mesh digests per LOD including a transition side, a LOD
   selection digest, a scatter digest. The test prints a paste-ready pin
   table when pins are empty, and asserts the fixture really edits at least 5
   of its chunks, so the test can fail.
6. **Version every maths change that alters saved or replicated results,
   keep the old maths, pin a golden digest per version.** A dig-brush rewrite
   changed carved rock without touching any content file. A host and a
   client on different builds passed the join check (which hashed only
   content tables) and carved different rock (a High finding), and old saves
   replayed their op tails with the new maths, so small old caves reshaped on
   load. The fix: an `EDIT_OP_VERSION` constant, join refuses a mismatch,
   every saved op carries its version, `apply_point_v(op, version, ...)`
   keeps each old version's maths, old-version chunks are force-compacted on
   the next save, and a golden test fails with "bump the version and keep the
   old maths" when an output changes without a bump.
7. **Bump `GENERATOR_VERSION` on any generator number change, and confine
   new features to a region when you can.** Any constant change moves every
   hash. The coast feature only touched columns within a fixed reach of the
   shoreline, so inland columns stayed bit-identical and only the LOD
   selection pin moved.
8. **Every op is a pointwise function of (integer position, old sample),
   seeded only by op data.** Then every LOD and every peer reads the same
   sample at a shared point. The "random" pickaxe strike hashes the strike
   centre and the sample's integer position (splitmix64) and uses `libm`
   trig; six overlapping strikes gave the same world hash in forward order,
   reversed arrival, swapped seq numbers, after save and load, and after a
   delta export and import.
9. **Determinism comes from seq order, not commutativity.** Dig, Fill and
   Flatten do not commute. Canonicalise a batch by seq, drop exact
   duplicates, refuse two different ops with one seq, reserve seq 0, and keep
   each chunk's last applied seq so replays and overlapping join tails are
   harmless.

## Edits and remesh

10. **Dirty neighbours through the mesher's apron.** A chunk's mesh reads
    samples -1 to 33, so an edit near a face changes a neighbour's mesh
    without changing its samples. Pad the remesh set by 1 low and 2 high,
    and test a dig on a true 2x2x2 chunk corner that must remesh exactly 8
    distinct chunks. The first corner check dug where no y plane was crossed,
    dirtied 4 chunks and counted each twice.
11. **Validate a whole batch before applying any op.** Radius bounds, y inside
    the world, no air fill. A bad batch changes nothing and returns empty.
12. **Validate geometry inputs: finite floats, bounded coordinates.** NaN
    passes every `<=` comparison; an infinite ring radius made column
    selection loop to `i32::MAX`; x or z near `i32::MAX` overflowed the
    origin maths.
13. **A harvest needs its own "scatter dirty" signal, and the host checks
    `is_harvested` before paying out.** A harvest changes no samples, so it
    remeshes nothing, yet the tree must vanish. Idempotency is per seq, not
    per slot, so a re-harvest with a new seq still applies: a review found
    re-harvests paying out every time.
14. **Item drops come from Dig only.** The first version counted building-pad
    flattening as removed rock and handed out free stone.
15. **When the mesher reads the air-side material, ops write material into
    the air band.** Taking a vertex's material from the solid side picked
    deeper strata on steep slopes in a grid pattern; switching to the air
    side made fresh gravel pads show the old moss until Flatten wrote its
    material up to 1 m above the new surface.
16. **Match the engine's rotation convention exactly and test it at a
    non-axis angle.** A protection volume was mirrored against its flatten
    pad and only a probe at 30 degrees showed it.

## Meshing, LOD and colliders

17. **Unweld in Rust for a flat-shaded look.** Shared vertices blend normals
    and materials across faces. Emit 3 vertices per triangle with the face
    normal on each, and keep each corner's own material so the shader can
    dither borders per texel.
18. **Prove crack-freedom with a test that can fail.** Dig on a LOD 0 / LOD 1
    seam, mesh the fine blocks and the coarse block with its transition side,
    assert every fine seam edge exists in the coarse mesh; then mesh without
    the transition side and assert the seam does NOT match.
19. **Balance the LOD quadtree 2:1 and mesh only surface columns.** Transvoxel
    transition cells span one LOD step. Meshing air and deep rock wastes the
    pool. Result: 2 km at 12 m/s over four LOD rings with zero hole frames,
    about 380 blocks loaded.
20. **Collide against the render triangles, at LOD 0, near the player only.**
    The LOD 0 positions are exactly the face list `ConcavePolygonShape3D`
    wants. Measured: 3,700 faces in 0.10 ms, collider swap 1 to 3.4 ms, Jolt
    step under 0.4 ms in swap frames, dig to swap 18 ms, never inside solid.
    A 47k-vertex collider took 5.8 ms, which is why collider builds go
    through a budgeted queue.
21. **Set Jolt explicitly in an agent-written `project.godot`.** The default
    engine setting is still Godot Physics unless the project was created by a
    4.6+ editor. Lint it.

## Streaming and the main thread

22. **Workers make `Vec`s; the main thread converts only what it hands out.**
    The first dig-first change converted every finished result on the main
    thread, stale ones included: one Mac frame spent 118 ms in the streamer.
    A Rust-side ready buffer plus `poll_results_of(generations)` and a
    cancel that discards unconverted results brought the worst step to 7 ms.
23. **Snapshot the world for meshing; never hold a read lock across a mesh
    job.** Workers holding the world lock for 3.4 ms per job blocked the
    main thread's edits. Copy-on-write `Arc` chunks make a snapshot a few
    pointer copies.
24. **Every per-frame query is O(changed), never O(loaded x pending).** A
    hole check scanned every loaded block for every pending block's cell:
    12 to 20 ms a frame at chunk crossings, a 58 ms spike on the Mac. A
    coverage map made it 0.027 ms and took frames over 20 ms from 106 to 1.
    Only the QA gate called that scan: slow code also hides in test helpers.
25. **Budget uploads by predicted cost, carry the rest over, always do one.**
    An edit allowance of 12 ms let a dig frame reach 35 to 42 ms on the Mac;
    3 ms plus a predicted-cost check took p99 from 23.4 to 13.7 ms.
26. **Edits jump the queue, nearest LOD 0 first.** A priority worker heap took
    a remote player's remesh 120 m away from 131 ms (FIFO) to 22 ms.
27. **Pool meshes and refill them in place.** A fresh `add_surface_from_arrays`
    stalls about one GPU frame when the GPU is busy (15 to 19 ms, whatever
    the mesh size); a `RenderingServer` path stalls the same. Preallocated
    tiers refilled with `surface_update_*_region` took the worst upload from
    18.4 ms to 0.09 ms. To make that correct, Rust writes normal and tangent
    bytes exactly as Godot stores them (checked byte for byte against a real
    surface dump), zeroes the tail past the vertex count, and sets
    `custom_aabb`.
28. **Forget every requested generation on every exit path.** Upload, stale
    drop, cancel, retarget, supersede. With real cancellation the map grew to
    2,255 entries against 370 expected; an abandoned edit re-request
    resurrected a retired block as an orphan mesh. Expose the count and
    assert it in a test.
29. **Cancel drains finished results first.** Cancelling 9,000 requests
    without polling leaked 85 meshes past the bounded "dropped" set.
30. **A stationary dig that widens a column retargets.** Retarget ran only on
    crossing a 32 m line, so a player digging straight down never saw the
    new block.
31. **No nodes for empty blocks, and no-op work never feeds a cost
    estimator.** Empty blocks re-queued for colliders drove the running cost
    estimate from 1.65 ms to nearly zero, and the guard then let a real 5.8
    ms build land on a busy frame.
32. **Swap visuals atomically.** Rebuilding a column by freeing all its
    multimeshes first blinked every tree in it when one was chopped. Build
    the replacement, then free the old.
33. **Visibility-range LOD twins need begin and end margins,** or walking
    inward leaves a band with neither mesh and walking out draws both.
34. **Prewarm the pipeline of every scattered mesh kind at load.** First
    sight of each kind hitched 30 to 93 ms; a hidden one-per-mesh draw for
    120 frames at setup took the worst frame from 121 ms to 32 ms.

## Saves and join

35. **CPU work before the write lock.** Holding `BEGIN IMMEDIATE` across zstd
    compression of 256 chunks made main-thread record writes wait up to 37
    ms. Compress first, then one short transaction with 1 ms busy retries
    (SQLite's own busy backoff turned a 9 ms wait into 37 ms).
36. **The background saver opens its own connection per job.** A cached idle
    connection pinned the WAL files, and a save from an old world could hand
    failed ops to a new one.
37. **Trim logs inside the save transaction with one ranged statement.**
    Deleting 1,000 op rows one by one plus a TRUNCATE checkpoint cost the main
    thread 48 to 57 ms; one ranged `DELETE` in the save transaction costs
    0.05 ms. TRUNCATE checkpoints only at close or SIGTERM.
38. **Never checkpoint on a per-action path; batch per-action writes.** A
    remote dig wrote its op (5 ms) and then the player's inventory with a
    checkpoint (10 ms): 70 of 71 slow frames in the full scene followed a
    remote dig. The same writes in one batch cost 0.15 ms.
39. **Decode network chunk data with hard caps.** A fixed-size snapshot behind
    `zstd::decode_all` on untrusted bytes is a decompression bomb. Cap the
    compressed input, read at most the snapshot length plus one from a
    streaming decoder, require the exact length, refuse unknown format bytes,
    and test a 10 MB bomb, truncated and garbage input.
40. **XOR the chunk snapshot against the generated base before compressing.**
    Edited-chunk deltas fell from 13 to 21 KB to about 150 bytes. The base
    costs about 1.35 ms per chunk to regenerate, so pace imports (about 4 a
    frame): 166 chunks in one poll took 175 ms; paced, the host's worst frame
    was 8.6 ms.
41. **Join is snapshots plus the buffered live tail in one batch, proved by a
    digest.** An op that straddles a near chunk and a deferred chunk defers
    every chunk it touches, or the near chunk's seq rises past it and it is
    skipped there.
42. **Version the schema with `PRAGMA user_version`, refuse newer, migrate
    older inside one transaction, and keep a committed old-schema save that
    must load to a pinned digest.**
43. **Store `null` as NULL.** GDScript `null` stringified to `"<null>"` and
    went into the database.
44. **Install a SIGTERM flag in the bridge.** Godot installs only a debugger
    SIGINT handler, so a plain `kill` ended the headless server without
    saving. A `signal-hook` flag polled each tick lets it save, checkpoint and
    exit 0.

## Build glue

45. **Run cargo from `rust/` so `.cargo/config.toml` applies.** Cargo reads it
    from the working directory, not `--manifest-path`; the test script and the
    build script used different flags and rebuilt each other's target.
46. **clang plus mold needs `-C linker-features=-lld`** on recent Rust, which
    otherwise links with its bundled `rust-lld`.
47. **Copy the built library to a temp name, then rename,** so a running
    Godot never maps a half-written `.so`.
48. **Fixed export order: release extension, headless import, export.** A
    cold worktree must never pack a stale or missing library.
49. **Pin exact versions** (`=x.y.z`) of gdext with its matching `api-4-x`
    feature, the mesher, noise, hash, SQLite, zstd and rayon. A changed
    dependency breaks parity silently.
50. **An excluded GDExtension drops out of a server export cleanly; naming its
    classes in a server script does not.** Load optional classes with
    `ClassDB.class_exists` and `load()`.

## Measuring

51. **Split warm-up from flight in every counter, and a gate fails on zero
    samples.** A "dig shows in 100 ms" gate passed with no dig measured; hole
    frames mixed the first ring load into flight; post-run stills overwrote
    in-run maxima.
52. **Wall-clock unit tests use medians plus a mutation check.** A single
    sample flaked under load; medians over 20 samples still caught the O(n^2)
    retire scan (48 ms against a 15 ms bound).
53. **QA cameras and walks are frame-rate independent.** A per-frame `lerp`
    and a frame-counted walk made the same run 5,466 frames on one machine
    and 7,100 on another.
