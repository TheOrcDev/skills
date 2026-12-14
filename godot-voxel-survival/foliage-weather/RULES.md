# foliage-weather rules

Each rule has its reason and the Long Thaw finding behind it. Costs were
measured on a desktop CPU's 2-CU integrated GPU at 1080p unless noted.

## Wind

1. **One global wind, phase-locked to the synced world clock, periodic with
   no wrap jump.** In co-op the session owns the clock, so the local day
   length was 0 and the wind integrated local frame time from the moment of
   joining: every client swayed out of phase. Wrapping at the end of a 30
   minute day also snapped every tree's phase by 132 degrees at midnight.
   Feed the synced (day, time, day length) into the wind clock and round
   every angular speed to a whole number of turns per a 600 s period, so the
   clock wraps at 600 s with no visible jump and stays a small float.
2. **Wind on a connected crown composes two unit-determinant shears around
   the root,** so the shell cannot self-intersect: 833 mesh checks (17
   specimens, 49 wind and snow states) found none.

## Grass

3. **Build grass cells inside a measured per-frame budget.** Each 8 x 8 m
   cell fired about 167 single script-to-native raycasts: 12.9 ms a cell; one
   dig dirtied 15 cells and stalled 25.8 ms a frame for 8 frames. One batched
   native ground query per cell, and dirtying only cells that overlap the
   edit, took the full ring from 800 ms to 167 ms total and the worst frame to
   1.06 ms.
4. **Test a periodic cost where it happens.** A median-of-all-frames budget
   missed a 15 ms stall injected into the cell-finish step, which ran on 1.5%
   of frames. Assert the median of the cell-finish frames; the injected stall
   now fails 3 of 3, the normal build passes 3 of 3 under 24 busy CPU workers.
5. **Distance fades scale all three axes, from one constant.** Scaling only
   height left leaning tips 7 to 12 cm out of slopes before the cull popped
   them; the shader also hard-coded a radius the view had changed.
6. **Snap each tuft to the ground at its own footprint.** Extrapolating along
   one ray's hit plane put a tuft in mid-air over a convex crest. Snap per
   tuft (a few steps using the voxel density as depth), sink the root 3 cm
   plus 8 cm on slopes, and test every root at or below ground.
7. **Ground-cover discs under grass were the most error-prone part of the
   meadow.** Flat octagons read as dark octagons from above; when the blade
   fade moved in and the discs did not, bare "lily pads" covered 56% of the
   grass area; a snow "lay" factor un-sheared the slope-aligned disc and
   lifted it 28 cm out of banks along every thaw edge. The later pass replaced
   discs with short splayed basal leaves.
8. **Put constant colours on whole palette steps.** With `floor(c * 48 +
   0.5) / 48` quantisation, a constant sitting at a half step (0.0734 x 48 =
   3.52) flipped with any noise and made a 33% brightness maze.
9. **On an integrated GPU foliage cost is pixels and render modes, not ALU.**
   `specular_disabled` saved 0.3 to 0.4 ms with no visible change, Lambert
   instead of Burley 0.1 to 0.17; removing branches and packing varyings
   saved nothing. What helped: vertex early-outs for blades already faded out
   (80% of the inner LOD ran full wind and snow maths invisibly, in both depth
   and colour passes), fading the ground cover with the blades, merging four
   flower multimeshes into one draw per cell (55 draws to 22). Final 1.95 ms
   at eye height, under the 2 ms budget, with more detail.
10. **Probe shader variants in one run.** Swap shader text on live materials,
    wait about 90 frames for the compile, time, repeat. One export per variant
    wastes hours.

## Trees and shrubs

11. **LODs of one plant share structure, bounds and pivot; swap atomically.**
    Generating each LOD from a different seed made crowns flip sides (a pine's
    centroid jumped 1.44 m; a birch lost half its crown at 90 m). One shared
    wind-expanded bounding box per species and column across LODs; bands 0 to
    40, 40 to 90, 90 to 200 m with an 8 m margin and fades off; only the near
    batch collides (a simple trunk cylinder); never cull trunk and crown
    separately; turn off the importer's own LODs and mesh compression.
12. **Clean generated tree meshes before use.** Weld; keep the largest
    connected body (a birch had a separate floating tuft, other takes had 5 to
    11 pieces); metres and a root pivot from the foot; repair before
    simplifying; decimate per LOD and reject any LOD that is not watertight,
    splits, loses more than 10% of height, exceeds budget or self-intersects;
    bake wind weights with one phase per bough shared by every LOD; mask baked
    white "snow" out of the albedo (snow is a runtime effect); clamp albedo to
    remove baked highlights. Budgets that shipped: 3,800 / 2,900 / 2,400
    triangles per tree.
13. **Space wide crowns without moving the host's data.** Wider generated
    pines on a 4 m scatter grid interpenetrated. Scale each crown to fit its
    3x3 neighbourhood (across chunk seams), keep positions and harvest slots,
    rebuild the neighbourhood when a tree is felled: 962 overlapping pairs to 0
    over 81 columns.
14. **Measure scatter cost with interleaved blocks at a fixed camera.** On,
    off, off, on, on, off; 100 frames after 32 settle frames; uncapped;
    exclusive lock. An independent re-measure of a claimed +1.61 ms got +1.58.

## Snow and wetness

15. **Snow and wet colours match across terrain, grass and trees, in linear
    space.** Foliage snow written as (0.86, 0.89, 0.93) linear was far brighter
    than terrain snow; use the terrain's mid ramp. One wetness global: bark and
    needles 35% darker and smoother, grass 25%; wet in 45 s, dry over 3
    minutes, chosen so a late joiner converges inside the shortest state.
16. **Lying snow is a ground layer plants sink into, not white stems.** Grass
    whitened its lower stems while the ground stayed green: rows of white
    stubs, the first thing anyone saw. The terrain draws snow on covered
    texels and every plant samples the same field at its root and sinks by the
    local depth; the depth test hides the rest, so any mesh works with no snow
    code of its own.
17. **Snow on boughs is clumped, faces up, and sags by what the species
    holds.** Per-texel white noise gave salt-and-pepper dots: use smooth value
    noise in blobs weighted toward bough tips. A far-LOD snow floor dusted
    undersides: multiply by `step(-0.1, NORMAL.y)`. A bare birch sagged more
    than a loaded spruce until sag scaled with how much snow the species holds.
18. **One world-space 3D snow field at stable texel centres.** A 2D field
    made long stripes down slopes. Retention from the surface normal (none
    below 0.45 up, full at 0.85), nothing below sea level, thaw only removes
    texels, dug soil on slopes holds none, and a snow texel clears every other
    material modifier (a "broken rock" darkening survived the snow override and
    greyed snow on steep gravel). Clamp catchment maths: at full load a north
    slope bonus went negative and opened bare texels on north roofs.

## Weather

19. **Weather is host-authoritative; visuals derive from replicated
    scalars.** State travels in join snapshots, front changes, saves and a
    20 s refresh (background browser tabs throttle). A refresh with the same
    id and sequence must not restart the 8 s blend. No players, no weather
    time. The dedicated server makes no precipitation or audio nodes.
20. **Every weather state is handled explicitly.** Two fronts the picker
    rolled (a dry freezing gale, a warm mist) were missing from the `match`,
    fell through to a generic rule and melted lying snow 2.06 times faster
    than rain on freezing nights: 20 to 33% of transitions. Hold, melt-only to
    a floor, or build-only per state; test monotonic behaviour over every
    reachable state.
21. **Shelter needs a camera-following height mask with one owner, and a lint
    that enforces it.** Per 0.5 m column in a 64 m window: the shelter height
    and the first surface. A lint fails any scene that pushes ground snow
    without the mask. Recentring with a script sort stalled 32 ms (prebuilt
    ring order: 0.12 ms); recentring dropped pending dirty columns, so a fresh
    cave kept phantom snow for 8 s; waking the mask only when snow started
    left caves unsheltered for up to 2.5 s; switching it off in dry weather
    made caves pop bright once it also drove cave darkening. Keep it always
    on, slow when dry.
22. **Precipitation is one camera-local multimesh, zero draws when dry.**
    Shelter from the same mask in the vertex shader, splashes at the mask's
    first surface, desktop and web instance caps, fine specks rather than big
    squares, no emission.
23. **Weather perf gate: matched views by states against a clear control,
    median of paired ratios.** Five fixed views by five states, same seed,
    warm-up then 120 timed frames after streaming settles. The log must show
    the expected renderer and a completion marker, and no shader error or
    software rasteriser. Desktop compares frame time; web compares
    throughput.
24. **Loop audio seams are checked by numbers.** The jump across a rain loop's
    seam against the interior p99 of sample differences (0.004 against 0.021).
