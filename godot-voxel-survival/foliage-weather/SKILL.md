---
name: foliage-weather
description: Builds grass, flowers, shrubs and trees, one shared wind, and host-authoritative weather with lying snow, wetness, rain and snowfall for a Godot 4.7 voxel survival game, all driven from a small table of project-level shader globals with one owner each. Covers grass cells built inside a frame budget, LOD bands that share structure and bounds, cleaning generated tree meshes, wind phase-locked to the synced world clock, snow as one world-space field that terrain and plants read the same way, a camera-following shelter mask for caves and roofs, every weather state handled explicitly, and gates that compare matched views and states against a clear control on both renderers. Use when adding or tuning vegetation, wind, weather, snow, rain, wetness or seasons, when foliage costs too much on an integrated GPU, when plants float, pop or glow, when co-op clients sway out of phase, or when the user says "grass", "trees", "foliage", "wind", "weather", "snow", "rain" or "blizzard".
---

# foliage-weather

Vegetation and weather share one contract: a handful of global shader
uniforms (wind, snow cover, ground snow, wetness, player push, a shelter
mask), each written by exactly one module and read by every shader that
needs it. The host simulates weather and replicates a few scalars; every
visual is derived from them on each client, so every player sees the same
storm and the dedicated server never loads a foliage shader.

Read [RULES.md](RULES.md) first. The globals table is
[references/globals.md](references/globals.md); the steps are in
[WORKFLOW.md](WORKFLOW.md).

## The shape

```
host weather sim (seed, day, hour, transition counter)
  -> state {id, seq, remaining_s, wind, snow_load, wet_load, ...} in join snapshots, front changes, saves, a 20 s refresh
client day/night driver: blends fog, sky, sun, wind, precipitation over 8 s; owns the wind module and the shelter mask
wind module -> wind_vec, wind_time (synced clock, periodic), snow_cover, ground_snow, foliage_wet
shelter mask -> a 64 m camera-following height texture: no snow or rain under roofs, in caves and tunnels
shaders: terrain, grass, flowers, shrubs, trees, props, precipitation all include the same wind and snow code
```

## Hard gates

1. **Budgets on the integrated GPU, measured as A/B blocks:** grass at most
   2 ms GPU, trees at most 3 ms, a grass cell build at most about 1 ms of a
   frame, weather states within a few percent of a clear control (Long
   Thaw: 5% clear, 6% overcast, 10% rain and snowfall, 12% blizzard).
2. **Every LOD switch draws exactly one LOD:** at most one double-draw frame
   at the boundary, zero blank frames, walking both ways across each band.
3. **Co-op:** two clients show the same wind phase and the same snow; a late
   joiner converges inside the shortest weather state.
4. **Every weather state is handled** in the surface-load rules, tested over
   every state the picker can roll.
5. **Shelter:** no snow or rain inside a cave, a tunnel or under a roof, from
   the first frame of a dig, on both renderers.
6. **Both renderers compile every foliage and weather shader,** in
   `tools/test.sh`.

## Do not

- Do not integrate a visual clock from local frame time in co-op.
- Do not give LODs of one plant different seeds, bounds or pivots.
- Do not paint snow on plant stems; plants sink into a ground snow layer.
- Do not fire hundreds of script-to-native raycasts per grass cell.
- Do not use alpha cards for final foliage or emission anywhere in it.
- Do not let a weather state fall through to a default rule.

The texel and lighting rules these shaders follow are in
[matte-look](../matte-look/SKILL.md). Back to [the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
