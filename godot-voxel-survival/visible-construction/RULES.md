# visible-construction rules

## Size and layout

1. **Fix one size standard for every body before the first kit ships.**
   Sockets never change after release, so the smallest and largest bodies
   decide the numbers on day one. Long Thaw's:

   | Element | Requirement |
   |---|---|
   | Door | exactly 1.4 m wide x 2.6 m high |
   | Floor to floor | 3.0 m, 2.7 m clear under beams |
   | Stairs | straight flights only (dog-leg allowed, no spirals), at least 1.4 m wide, rise at most 0.25 m, going at least 0.35 m, landings at least 2.0 m deep, headroom at least 2.6 m |
   | Use points | 0.6 to 1.1 m above the floor |

   Collider bands it must fit: small (1.0 m), standard (1.8 m), wide (2.1 m,
   r 0.45), large (2.3 m, r 0.55), and a four-legged body (a 1.7 m horizontal
   capsule plus an upright torso). The door comes from a horned head's span
   plus clearance and a hunched height; straight stairs come from the
   four-legged body's length. One storey needs 12 risers and about 3.85 m of
   going plus landings, so an upper floor needs about 6 m of clear length.
   Per-race door parts were rejected: they multiply the catalogue.
   Trap: twelve risers need eleven goings when the top riser lands on the
   landing. The first stair had twelve (4.2 m). Write down which one you mean.
2. **Every door has a keep zone, and every furniture slot clears every keep
   zone at every alternative position.** At least 1.4 x 1.5 m in front of each
   door; stair runs, landings and hearth fronts too. Furniture only goes in
   authored slots, so no player can ever block a door for any body. The lint
   checks slot footprints at full size against keep zones on the same storey.
3. **Options of a stage expose identical sockets; styles swap meshes only.**
   Upgrades swap options under stages that sit on them, and old saves must
   load. A style that plays differently is a separate option with its own
   effect: an effect hidden in a cosmetic style is an invisible balance change.

## Placement and terrain

4. **Validate placement identically on host and client; the host
   re-validates.** Sample the footprint plus pad on a 1 m grid by downward
   raycasts; reject no ground, a height range above the building's limit, a
   neighbour-to-neighbour slope above its limit, an overlap with another
   footprint plus pad, out of reach, too many unfinished sites; check every
   input is finite first. Height range limits the site; local slope rejects
   lumpy ground the range misses (1.5 m over a 6 x 8 plinth is about 8.5
   degrees). Reach is the nearest footprint edge, not the centre: a flat 6 m
   centre reach refused the longhouse. Return a reason the ghost shows.
5. **Flatten is one deterministic, sequenced, versioned terrain op.** Centre
   in mm, yaw as u16, half extents, pad, blend, depth, clear, material. It
   goes through the same op log as digs, so late joiners and reloads rebuild
   the same ground. Mixed builds carved different rock until the join
   handshake carried the generator and edit-op versions.
6. **Protection is a rotated 3D box that matches the flatten exactly.** The
   first box used the mirrored rotation: rotated buildings were unprotected
   at their ends and a mirror-image point outside was protected; it was right
   only at 0, 90 and 180 degrees. Use the inverse of the engine's own Y basis,
   test at 30 degrees against `Node3D.to_local()`, and test the dig sphere at
   its radius plus the edit band (1 m), because a dig's band nicked a
   protected box from just outside. Non-finite input counts as protected.
7. **One collider source for server and client.** Colliders from `-col` nodes
   in model files existed only on clients; on a dedicated server an honest
   player stuck at +0.24 m on the stair while the single-process suite was
   green. Bake boxes and convex hulls into the part JSON and build them on
   both sides through one collision-only node; strip physics from the
   visuals.

## Credit and refunds

8. **Credit in fixed-point integers; refunds only from what was deposited.**
   Store credit x100. A normal unit credits 100, a race perk unit more (data
   from the race file). The host takes only the units the deficit needs, by
   exact integer ceiling. Keep what each player actually deposited per stage
   and refund from that: refunding catalogue cost with a perk multiplier lets
   a player duplicate materials by building and tearing down. Floats drift.
9. **Write both sides of a deposit before acknowledging it.** Deduct and
   persist the losing inventory or chest before persisting the gaining site,
   so a crash cannot duplicate items. On load, drop per-stage deposit records
   beyond the completed stages.
10. **Deconstruct from the top only,** remove visuals in reverse support
    order, remove colliders at once, refuse while a built-in container is not
    empty, refund 100% within 10 minutes of completion and 75% after, always
    from actuals. Late join and reload rebuild the state directly; they never
    replay animation.

## Visible construction

11. **A piece appears only when the whole piece is funded, in support
    order.** Map each stage's credit to ordered tracks (stone before planks,
    rafters before thatch); a later track waits for the earlier one; bulk fills
    split into short beats; labour holds the last 20% of the final track.
    Partial credit stays hidden.
12. **Moving pieces are 100% opaque.** A screen-door fade-in made every
    descending piece see-through for the first 0.1 s (a third of the drop):
    trees showed through walls and shadows were stippled, visible in
    uncompressed release frames. A test reads every construction shader's
    text: no emission, no `discard`, no screen-space dither, no alpha on
    opaque shaders, roughness at least 0.89. Seeds that passed before are now
    caught.
13. **No piece passes through an earlier piece, a settled stage or the
    scaffold at any LOD during its descent.** Check the whole descent offline
    at 30 and 60 Hz against the real client triangles, commit the checked
    paths, and have a test compare them with the runtime data. Change a
    motion constant and the check runs again.
14. **Transient effects land, rest and retire; fasteners never pop.** Wood
    chips shrank before their apex and vanished 0.4 to 5.4 m up (0 of 90 ever
    touched a surface), and finished stages kept 720 dead chip triangles in 2
    extra draws. Now chips fly a ballistic path to the surface, rest 220 ms,
    shrink into their underside, and the batch retires. Pegs grew from zero in
    40 ms and popped at the LOD switch; now they lower clear, align and drive
    in strokes, stay visible across near and mid LOD, and taper before far.
15. **Stills wait for the reveal to settle.** Stills captured mid-reveal
    missed a wall and the roof. Gate on a `settled()` check, not frame counts.

## Budgets and the kit

16. **Hard per-building budgets, checked on the final model bytes.** Long
    Thaw's longhouse: at most 30k visible triangles near, 10k beyond 25 m, 2k
    beyond 65 m, 5 m hysteresis, at most 12 draws when settled; at most 2 ms
    added p95 and 4 ms p99 while building. The generated masters ran 36k to
    80k triangles each; one window pane was 1.95 million triangles and 65 MB,
    65 times a whole longhouse, and all 16 embedded orphan texture buffers.
    After reduction: 29,174 / 9,794 / 1,986 triangles in 9 draws.
17. **Load the kit once and share it.** Each site built its own kit; the
    second site's first frame re-instantiated a 63-node model: 8.08 ms against
    0.002 ms shared, a 26.7 ms spike. The worker animation repeated the
    mistake. A seeded unshared kit is now caught by a test.
18. **Dry-fit the kit off-engine before import.** Assemble fixtures on an
    integer socket grid; every declared joint within 1 mm; zero
    positive-volume intersections (winding number, not bounds); touching
    faces only; then again on the reduced LODs. Ship the checker with a
    negative suite it must reject (compressed pitch, missing bearing, off
    grid, door in a portal, blocked flue, stringer height used as stair rise,
    a point inside a closed shell). Trap: never repeat a stair by its total
    mesh height; its raised stringer ends made it 1.05 m tall while it repeats
    0.75 m up.
19. **Generated art is cleanup-only and provenance-hashed.** Record source,
    output and mask hashes; cleanup may strip internal shells and collapse bad
    edges, never add or replace faces; prove fidelity with median and p95
    master-to-raw surface distance; matte materials (no metal, no emission,
    roughness about 0.9). Hand-reshaping drifts from the approved look.
20. **A modular kit beats whole models.** 15 buildings from 16 reusable
    masters cost 300 generation credits against 1,950 for whole models, and
    players see real rafters from inside. Vary cut ends and grain
    deterministically to hide repetition, keeping joint faces fixed. One test
    take first; no automatic retries.

## The builder

21. **Hands seat on real surfaces, feet never skate, loads have inertia.**
    The first take failed 3 High and 3 Medium: a lashing scaled by assumed
    sizes protruded 20 cm into the hood; hands 16 cm apart on a post collided;
    40 to 74% of movement frames slid both feet; open claws pressed the back of
    7.5 m beams; timber sway was a hard-coded 1.43 degree sine; gates sampled
    every third frame and failed at 60 fps. Now: opposed side grips at least
    22 cm apart; at most 3% of hand vertices buried through the whole
    timeline including the withdrawal; zero self-intersection; planted
    world-space steps with stance slip under 0.15 m/s; sway as a sub-stepped
    spring-damper driven by stance and acceleration; a stowed mallet on a
    socket within 60 mm of the belt; every frame, three axes, 30 and 60 fps.
22. **Hand-off by callback with a ticket.** The site view offers one funded
    piece at a time to an optional `piece_consumer(piece, release) -> bool`;
    the worker calls `release()` on contact or cancel; release snaps the piece
    solid at its seat (0.000 mm, 0.000 degrees); a monotonic ticket makes a
    stale or double release a no-op; a lost contact times out after 10 s. The
    host simulation needs no new RPC.
