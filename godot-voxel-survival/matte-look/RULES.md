# matte-look rules

Each rule has its reason and the Long Thaw finding behind it. Godot 4.7.2,
Forward+ on desktop, Compatibility (WebGL 2) on the web.

## Texels and materials

1. **One world texel density, enforced; never resize a tile to fit.** Mixed
   densities break the pixel illusion at once. A layer compositor upscaled a
   64 px tile with `resize()` when a 128 px tile arrived, silently making 16
   texels per metre. Tile smaller images with repeats and test that pixel
   (0,0) equals pixel (64,64). A skinned character with a 1024 px index
   texture snapped light four times finer than the others: cap the snap grid.
2. **Pixel textures are lossless on every platform.** Block compression
   smears single-texel detail and differs per platform. A test fails on any
   texture import that is not lossless or that recompresses for 3D. Proof: a
   re-import gave stills identical to the bit (PSNR infinite, 8 of 8).
3. **One material per texel at borders: dither, never blend, and make the
   pick independent of corner order.** The mesher keeps each triangle
   corner's material and packs three material ids plus a corner index into
   `CUSTOM0`; the fragment rebuilds barycentrics and picks one material per
   texel against a noise value. Two triangles sharing an edge in opposite
   corner order split a texel block differently until the three
   (material, weight) pairs were pooled and sorted by material id first
   (audited over all 13 multisets). Later a noise value clamped to exactly
   1.0 on 11% of texels fell through to a zero-weight material and sprinkled
   specks along edges: clamp to 0.9999 and open the top threshold. Keep a CPU
   mirror of the pick and test it with thousands of random faces in every
   corner order.
4. **Painted tiles come from a deterministic generator.** A review re-ran it
   and got 17 of 17 files identical to the byte; hand-edited tiles cannot be
   re-checked.

## Light

5. **Snap the lit point to the texel centre, cap the move in metres, push
   slightly off the surface.** Compute the screen-space step to the texel
   centre from derivatives and apply the same step to the view position (this
   works for UV-mapped, triplanar and skinned meshes). With only a
   screen-space clamp, grazing curved limbs moved the lit point decimetres off
   the mesh: cap it at 4 cm (a 32-per-metre texel's half diagonal is 1.1 cm)
   and push 6 mm to 1 cm along the normal against shadow acne. On sloped
   faces, solve the face plane along the dominant axis, or the projection
   partly un-snaps the light. Snap skinned meshes in skin UV space so lit
   texels ride with the skeleton (checked over 12 walk frames at 2x: no
   swimming).
6. **Flat-shaded voxel terrain needs its own `light()`, and then you own the
   sun.** A shadowless lantern 1 to 2 m away lit each unwelded 1 m triangle as
   a hard-edged plate under plain N.L. A custom `light()` replaces all
   built-in lighting, so the sun is Burley diffuse plus Schlick-GGX specular
   copied line for line from the engine's own shader (a reviewer extracted
   the engine shader and diffed it). It cannot be bit-exact: the engine
   multiplies specular by an energy-compensation term custom `light()` cannot
   see. Measured: sunlit turf 0.38 of 255 darker, snow 0.03, max 2. Cost:
   equal or slightly cheaper.
7. **Point lights on flat faces use a ramp floored at zero.**
   `smoothstep(0.0, 0.5, N.L) * 0.8 / PI`. The first ramp started at -0.5, so
   faces 30 degrees past perpendicular took half the peak at N.L = 0, and warm
   light leaked over crests and through thin walls: 5,870 dark pixels
   brightened by up to 84 of 255. With the floor at 0, pixels lifted by more
   than 8 fell from 169,725 to 20,213, all genuinely facing the light. Guard
   specular with `ROUGHNESS > 0.0 && N.L > 0.0`: the engine guards roughness 0
   internally, a hand copy must too. Keep a uniform toggle for A/B stills.
8. **Prove "no visible change" with a still diff, not by eye.** Same-shader
   runs of one scene differ by about 0.001 mean (8-bit units) on the
   integrated GPU. A refactor meant to be identical stays inside that; an
   intended change is quoted as mean signed difference, p95 and max per
   region. [scripts/still_diff.py](scripts/still_diff.py) prints those.
9. **Every look gate shoots midnight.** Godot's procedural sky cover is
   additive: with its modulate left at white 0.85, midnight got +0.7 of white
   cloud, which also fed sky ambient and reflections. The art-direction
   scenario's latest shot was 21:30 indoors, so nobody saw it. Lerp the cover
   modulate from a near-black night colour by the day factor, and assert
   brightness order noon > golden > blue hour > night, and night not black.
10. **Smooth normals from `SurfaceTool.generate_normals` bleed across hard
    edges** (it smooths by position, so cylinder caps bleed into sides). Build
    flat faces by hand for props. Voxel gradient normals band on gentle slopes;
    area-weighted face normals fix it.

## Glow, fog and fades

11. **Zero emission except real fire, tested in code.** Emissive pixels read
    as sci-fi and blow out under bloom. Tests fail on `EMISSION` in shader
    source, on emissive factors in imported models (generated models came
    with them), and on clipped 255 channels in release stills.
12. **Tight bloom, and fire is lit, not unshaded.** HDR threshold 1.2,
    intensity 0.35, bloom 0.02, SDFGI off: only fire blooms. In Forward+,
    `EMISSION` is ignored under `render_mode unshaded`, so the flames never
    triggered glow: use a lit material with black albedo and HDR emission.
    Tiny ember particles cast flickering shadows through the fire's own light:
    no shadows from embers and logs.
13. **One owner per environment property; layers recompute from a base each
    frame.** Two systems wrote the fog's sky-affect value; after one dark
    place a player without a lamp kept it at 0 for the whole session. Race
    fog modifiers instead scale density by a factor computed against the
    day-and-night base every frame, so they never compound and restore
    exactly.
14. **Fades are opaque dither discards with one shared 4x4 Bayer pattern.**
    Alpha breaks SSAO and sorting; one pattern makes the camera-occluder fade,
    the near-camera fade of your own character and LOD fades all look alike.
    Hard end caps on the occluder capsule made a crisp step on trunks;
    smoothstep them. A real-GPU check renders a red box on and off the camera
    line: 0.31 against 1.00 red coverage is a pass.

## Lamps on two renderers

15. **First use of a light type on WebGL 2 links shader programs mid-game;
    warm every lit variant behind the loading cover.** The first lamp toggle
    on web peaked at 925 ms cold, 191 ms warm, with 22 program links around
    it. Warm omni, spot and both together (shadowed and not) for every
    gameplay shader, on receivers inside the camera frustum and the light's
    range (the first warm-up meshes sat 4 km below the world and compiled
    nothing). Wait for terrain, grass and colliders first; stop warming when
    the cover times out. After: 0 late links, first toggle 30.8 ms against 31.0
    off.
16. **Keep a light visible at energy 0 on Compatibility rather than toggling
    visibility,** so the variant stays registered.
17. **Gate on the rendering method, not the platform.** A check on
    `OS.has_feature("web")` skipped desktop builds that fell back to
    Compatibility. Use `RenderingServer.get_current_rendering_method()`.
18. **Spot shadows on Compatibility only when the beam needs them.** Shadows
    always on stopped wall bleed but cost 6.3 ms on web; keeping the light at
    energy 0 then moved that cost into the lamp-off baseline: +6.25 ms (21%)
    every frame in daylight, per player carrying a lamp, and an on/off ratio
    read 0.99x. Forward+ keeps the shadow (0.5 ms). Compatibility casts five
    short rays along the cone and enables the shadow only when one hits a wall
    or overhang. Start the light just ahead of the head so the helmet does not
    shadow it.
19. **Double-sided foliage normals: orient by `FRONT_FACING` first, then
    blend toward the ground normal.** Blending toward +Y in `vertex()` and then
    flipping back faces in `fragment()` pointed back faces into the ground:
    black stalks under the lamp. Overwriting with +Y killed slope light and
    backlight. Correct: remove only the face normal's negative component
    against the root's ground normal, then `normalize(up + 0.32 * face)`.
20. **Compatibility colour paths differ: check web stills on their own.**
    A gamma `pow(2.2)` read darker on web; a web-only meadow palette replaced
    72% of the painted colours and flattened wetness and snow.
21. **A light-toggle gate must be hard to pass vacuously.** Windows by
    duration, not frame count (the first verifier crashed above 47 fps);
    absolute caps (web 33.3 ms, desktop 60 ms) beside relative peaks; state
    checks that the light exists and has energy; off, on and
    vegetation-hidden stills: beam coverage, zero unlit black vegetation, zero
    darker interior pixels. Any exception is pinned to an exact pixel with
    bounds and a unit test with negative controls.
22. **SMAA moves single edge pixels when a light toggles, and each launch
    freezes a different wind phase.** Do not infer causes from differences in
    darker-pixel counts across launches. Pin wind for paired stills, keep it
    live for timings.
