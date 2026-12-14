# Streaming, upload and colliders

## Data shapes

| Thing | Shape | Why |
|---|---|---|
| Chunk | 32x32x32 cells at 1 m; y range fixed (Long Thaw: 8 chunks tall) | small enough to remesh in a few ms, large enough to keep draw calls down |
| Sample | `i8` signed distance in 1/16 m, positive inside, plus `u8` material | 2 bytes a cell; Transvoxel's sign convention |
| Cell order | x fastest, then z, then y | part of the hash: fix it once |
| World position | `i32` millimetres | networks and saves never carry raw floats |
| Material id | append-only `u8` enum, 0 = air; a lint compares it with the game's JSON | ids can never be renumbered silently |
| Op record | `seq u64 \| tag u8 \| body`, little-endian, concatenated | one byte layout shared by Rust and the GDScript encoder |
| Snapshot | version byte, coord, last seq, harvested bits, densities, materials; fixed length | canonical bytes to hash and to delta |

## The mesh result

- Unwelded triangles, 3 vertices each, the face normal on each corner,
  wound clockwise from outside (Godot's front face).
- `CUSTOM0` as RGBA8: the triangle's three corner materials plus a corner
  index (0, 127, 255) the shader turns into barycentrics, to dither material
  borders per texel.
- LOD 0 positions double as the collider's face list.
- Headless worlds fill positions only.

## LOD selection

- A 2D quadtree in x/z; roots at the coarsest LOD; a node splits while the
  focus is inside its ring (Long Thaw rings: 96, 192, 384, 768 m).
- A balance pass keeps neighbours within one LOD; faces next to a finer
  neighbour get a transition mask.
- Each leaf becomes a vertical stack of blocks covering only the surface in
  that column (widened by edited chunks), nearest first. Cache columns.

## The streamer step (fresh sketch)

```gdscript
func _step() -> void:
    var t0 := Time.get_ticks_usec()
    var done := 0
    var budget := BASE_MS + (EDIT_EXTRA_MS if _edits_pending() else 0.0)
    while done < MAX_UPLOADS:
        var r := _next_result()                 # held-over first, then edited blocks, then the rest
        if r.is_empty():
            break
        if _wanted.get(r.key, -1) != r.generation:
            _forget(r.generation)               # stale: forget it, never upload it
            continue
        var cost: float = _predicted_ms[r.lod]
        if done > 0 and _ms_since(t0) + cost > budget:
            _held.push_front(r)                 # next frame
            break
        var t := Time.get_ticks_usec()
        _upload(r)                              # pooled mesh refill; collider queued if LOD 0 and near
        _predicted_ms[r.lod] = lerpf(cost, _ms_since(t), 0.3)
        _forget(r.generation)
        done += 1
```

Long Thaw's numbers: 6 uploads or 3 ms a frame, plus 3 ms while an edit
remeshes; colliders for LOD 0 blocks within 48 m only, from their own
budgeted queue.

## Hold until covered

A block leaving the target stays visible until every pending target block
that overlaps its x/z footprint has uploaded. Coverage is checked in x/z, not
3D, because columns at different LODs reach different depths. Keep two maps
keyed by 32 m x/z cell, `cover` (loaded blocks) and `pending_cover`, updated
on every upload and retire, so the check is O(changed).

## Mesh pool

- Tiers of preallocated `ArrayMesh`es (Long Thaw: 12 tiers from 1,536 to
  73,728 vertices, multiples of 3).
- A block takes the smallest tier that fits. The tail past its vertex count
  is zeroed (degenerate triangles, invisible) and stays zero across shrink
  and grow. `custom_aabb` = the block's real bounds.
- Refill with `surface_update_vertex_region` and
  `surface_update_attribute_region`, using bytes Rust already laid out in
  Godot's surface format. A unit test compares those bytes with a surface the
  real renderer built.
- Prewarm tiers at load from measured peaks plus 15% plus 2.

## Worker pool

- One dedicated rayon pool, `clamp(cores / 2 - 1, 1, 4)` threads, with
  joinable thread handles so dropping the pool joins them before the library
  unloads.
- A max-heap of jobs by priority (`lod * 10000 + distance`, edits at -100000),
  ties FIFO, `f32::total_cmp` so a NaN cannot poison the order; each task pops
  the best job, not its own.
- Cancelled generations are skipped before meshing; finished-but-cancelled
  results are dropped unconverted.
- On `wasm32` there is no pool: jobs run inline, and no lock is held across
  submit so the inline path cannot deadlock.
