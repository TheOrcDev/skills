# Shader globals: one owner each

Declare these as project-level `global uniform`s in `project.godot`. Each has
exactly one writer; every other module only reads. A lint test greps the
sources for writers and fails on a second one (two writers of one fog value
once left it stuck at 0 for a whole session).

| Global | Type | Owner (only writer) | Readers |
|---|---|---|---|
| `cam_world_pos`, `player_pivot_world_pos` | vec3 | camera rig | dither include (occluder fade) |
| `wind_vec` | vec4 (xz direction, w strength 0 to 1) | wind module | wind include: trees, grass, flowers, shrubs |
| `wind_time` | float, wraps at 600 s | wind module, from the synced world clock | wind include |
| `snow_cover` | float 0 to 1 | wind module, from the weather state | foliage, props |
| `ground_snow` | float 0 to 1 | wind module | terrain, every plant's root sink |
| `foliage_wet` | float 0 to 1 | wind module | foliage, grass, props |
| `push_0` .. `push_3` | vec4 (player xyz, radius; w 0 = off) | grass view | grass and meadow |
| `snow_sky` + `snow_sky_rect` | sampler2D + vec4 | shelter mask | snow include, precipitation, terrain cave shade |

The day and night driver creates the wind module and the shelter mask, so a
scene with weather but no mask cannot be built.

## Periodic wind clock (sketch)

```glsl
const float PERIOD_S = 600.0;
// Round an angular speed to whole turns per period, so wind_time can wrap at
// PERIOD_S with no jump in any sway.
float wrap_w(float w) {
    return floor(w * PERIOD_S / 6.2831853 + 0.5) * 6.2831853 / PERIOD_S;
}
float gust(vec2 world_xz, vec2 dir, float t) {
    float a = dot(world_xz, dir) * 0.08;
    return 0.65 + 0.35 * sin(a - t * wrap_w(0.9)) * sin(a * 0.37 + 1.3 - t * wrap_w(0.333));
}
```

```gdscript
# wind module, every frame: derived from the session's synced clock, never from local delta
var world_s := float(day) * day_length_s + time_of_day_s
RenderingServer.global_shader_parameter_set("wind_time", fmod(world_s, 600.0))
```

## Weather state (replicated)

```jsonc
{"id": "snowfall", "seq": 41, "remaining_s": 212.0,
 "wind": [0.7, 0.0, 0.7, 0.55], "snow_load": 0.62, "wet_load": 0.1}
```

Clients predict `remaining_s` and the loads between updates, stop at the
target, and blend visuals over 8 s on a new `seq` only.
