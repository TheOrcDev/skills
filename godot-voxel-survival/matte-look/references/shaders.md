# Shader sketches

Fresh sketches of the patterns, for Godot 4.7 spatial shaders. They show the
shape; tune names, constants and includes for your project, and run the dual
renderer compile check on every change.

## Texel-centre light snap (include)

```glsl
// Move LIGHT_VERTEX to the centre of the texel this fragment samples, so light
// steps per texel. texel_coord = UV * texture_size (or the triplanar equivalent).
uniform float texel_snap_max_m = 0.04;   // cap the move: grazing limbs otherwise move it decimetres
uniform float texel_snap_push_m = 0.008; // off the surface, against shadow acne

vec3 texel_snap(vec3 view_pos, vec3 view_normal, vec2 texel_coord) {
    vec2 centre = floor(texel_coord) + 0.5;
    vec2 d = centre - texel_coord;                       // texel-space step
    vec2 dx = dFdx(texel_coord), dy = dFdy(texel_coord);
    float det = dx.x * dy.y - dx.y * dy.x;
    if (abs(det) < 1e-8) return view_pos;                // degenerate: leave it
    vec2 s = vec2(d.x * dy.y - d.y * dy.x, dx.x * d.y - dx.y * d.x) / det;   // screen-space step
    vec3 off = dFdx(view_pos) * s.x + dFdy(view_pos) * s.y;
    float len = length(off);
    if (len > texel_snap_max_m) off *= texel_snap_max_m / len;
    return view_pos + off + view_normal * texel_snap_push_m;
}
// fragment(): LIGHT_VERTEX = texel_snap(VERTEX, NORMAL, UV * tex_size);
```

## Custom light() for flat-shaded terrain

```glsl
void light() {
    float ndl = dot(NORMAL, LIGHT);
    if (LIGHT_IS_DIRECTIONAL) {
        // Copy the engine's own Burley diffuse and Schlick-GGX specular here, line for line,
        // from the Forward+ scene shader of your pinned version. Guard the specular:
        // if (ROUGHNESS > 0.0 && ndl > 0.0) { ... }
    } else {
        // 1 m unwelded faces: a soft ramp, floored at 0 so faces turned away never take light.
        DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * 0.8 * smoothstep(0.0, 0.5, ndl) / PI;
    }
}
```

## One material per texel

```glsl
// CUSTOM0 = (m0, m1, m2, corner) with corner 0, 127 or 255 per vertex.
// vertex():  bary = corner == 0 ? vec3(1,0,0) : corner < 0.75 ? vec3(0,1,0) : vec3(0,0,1)  (as a varying)
//            mats = CUSTOM0.rgb * 255.0  (flat varying)
// fragment(): pool equal materials, sort the three (id, weight) pairs by id,
//             h = min(texel_noise(texel_centre), 0.9999);
//             pick the first pair whose cumulative weight exceeds h; skip zero weights.
```

Keep a GDScript mirror of the pick and test it with random faces in all six
corner orders: the same multiset of corners must give the same texel.

## Bayer dither fade

```glsl
const float BAYER4[16] = float[](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
float bayer4(vec2 frag) {
    ivec2 p = ivec2(mod(frag, 4.0));
    return (BAYER4[p.y * 4 + p.x] + 0.5) / 16.0;
}
// fragment(): if (keep < bayer4(FRAGCOORD.xy)) discard;   // opaque, sorts, keeps SSAO
```

## Night sky cover

```gdscript
# The procedural sky's cover is additive: dim its modulate at night or clouds glow.
sky_material.sky_cover_modulate = NIGHT_COVER.lerp(DAY_COVER, day_factor)   # NIGHT_COVER ~ (0.03, 0.04, 0.07, 0.5)
```

## Rendering-method gate

```gdscript
static func is_compatibility() -> bool:
    return RenderingServer.get_current_rendering_method() == "gl_compatibility" \
        and DisplayServer.get_name() != "headless"
```
