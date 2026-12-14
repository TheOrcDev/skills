# trellis-props rules

## Inputs

1. **The generator gets the object alone, on flat key grey, with nothing
   missing.** Library concepts carried a ground patch and a grey scale
   mannequin: drop both (except ground the object really sits in, like a
   fire's stone ring). RGBA on transparent or flat `#C8CCCF` with a border.
   Subject-lift tools drop parts (one dropped an axe's head); if the cutout
   fails, ask the image model for an edit onto plain grey instead of running
   the generator (6 of 14 in the test batch). Remove loose extras from the
   picture, never from the mesh afterwards.
2. **One picture for solid objects; three views from the first try for open
   or sparse shapes.** One picture gave sparse trees a flat crown.
3. **Real sizes in metres in the manifest, and check the scale axis.** Three of
   14 models were scaled along the wrong side: a chest 50% too big, a boulder
   3.6 m deep instead of 2.8 m wide, a fence 2.05 m tall. An in-game layout
   scene now fails on overlapping boxes, a model base more than 5 cm off the
   ground, or a scale character within 0.4 m of a model.
4. **Model sheets for 3D carry no baked glow, light or background.** 1:1, at
   least 1024 px, one connected silhouette, a clear border, no cords, loops,
   steam, gaps or transparency (steam and detached cords broke
   reconstruction).

## TRELLIS.2 on Colab

5. **Pin everything and use one seed.** The TRELLIS.2 commit, every native
   dependency, the weights revision, the mask model and the feature model;
   seed 1 for every id; each `<id>.result.json` records all of it, with the
   input and output hashes, the GPU, peak memory and time per attempt.
6. **Check model licences first.** An export path that needed a GPU
   rasteriser with a restrictive licence was replaced with one that does not;
   several other open 3D models were excluded for territory or
   non-commercial terms.
7. **Compute and inspect every mask before any reconstruction.** Render all
   masks on one sheet and check: no leftover key colour, supports visible on
   all sides, every small part intact, necks and corks closed. A mask model
   stripped a wooden trencher from a dish; an input step erased two loose
   chunks. Inputs with a good alpha bypass the auto-mask.
8. **A fixed fallback ladder: `1024_cascade` once, then `512` once.** Guard the
   raw face count: the mesh library runs out of GPU memory on a 24 GB card
   above about 12 to 13 million raw faces. In the first batch 7 of 8 fallbacks
   were the face guard, not a real out-of-memory (raw faces 12 to 34 million
   at 1024). Record raw faces so the guard can be tuned; raising it from 12M
   to 13M let one item stay at 1024.
9. **Restart the session after any CUDA out-of-memory, before the fallback.**
   The next GPU call in the same process fails in 0 s with a stale "out of
   memory": in one batch it wrongly failed the 512 retry, in another the next
   item's first call. Restart the kernel (same VM), reload, then the single
   fallback; record the failed call as stale.
10. **Budget compute units like money.** Check the balance, keep a fixed
    reserve, never buy; check during the batch and stop before the reserve;
    delete the runtime and confirm no active sessions; unassign the GPU in a
    `finally`, because an assigned VM burns units while idle. Measured: 25
    models for 5.0 units, 20 for 2.8 (13 minutes of setup), 4 for 2.1 with two
    restarts. An estimate of 0.56 units had left out setup.
11. **Checksum transfers twice.** Each zip against the hash printed in the
    notebook, then every file with `sha256sum -c` on the build box. Give
    per-id metadata unique names: three `mask.json` files overwrote each
    other on extraction.
12. **Raw output is a raw master with its own review, never a game asset.**
    All 24 raw meshes of the first batch failed the game gates for five
    reasons: normalised to a unit cube (0.83 to 6.67 times the target size);
    centred on y = 0 (bottoms buried 0.13 to 0.5 m); 75 to 80k triangles (37 to
    40 times the budget) with two 1024 textures; metallic 1.0 with a baked
    metallic-roughness map (one item pitch black, 14 of 24 glossy); internal
    cavity skins on 22, pinholes on 12, floating shells on 12. Triage each:
    KEEP, WATCH (keep only if decimation stays clean), REDO (regenerate or
    route to Tripo).

## Ingest (every source, same gates)

13. **Nothing skips a gate because of where it came from.**
14. **Category budgets live in one table read by both Blender and the Godot
    check:** triangle band, texel density (64 or 32 per metre, within 15%),
    archive cap, collision mode, LOD ratios, origin mode (ground centre or
    grip). Decimate to 70% of the band so collapse tolerance stays inside it.
    Example bands: bundles 300 to 2,000, logs 500 to 3,000, weapons 800 to
    4,000, furniture 1,000 to 8,000, creatures 3,000 to 15,000.
15. **Texture size in 8 px steps, not powers of two.** A power-of-two jump
    doubles the density, wider than the 15% lint. Solve for the square size
    that lands the area-weighted density closest to the target
    ([scripts/texture_size.py](scripts/texture_size.py)). LOD1 can still drift
    just under the floor after decimation: log it.
16. **Pixel textures embedded in a GLB must import uncompressed, and the
    texture test must cover them.** Every one of 71 ingested GLB imports used
    the default embedded-image handling: each 16 to 144 px texture became DXT5
    (errors up to 51 of 255; 19x19 silently padded to 20x20). The existing
    "never compress the pixel look" test only read `.png` imports. Set
    `gltf/embedded_image_handling` to uncompressed (or extract), and prove it
    with a live probe: an RGBA8 image equal to the PNG to the byte.
17. **Ground colliders together with the mesh.** A grounding step moved the
    vertices but not the collider nodes: a clamped box collider sat 11 mm
    under the floor, enough to float a 28 mm prop by 40% of its height.
    Re-ground and centre every collider from the final vertices; assert
    collider `min_y == 0` with seeded faults; audit the live collision shapes
    in the engine (0.000 mm on 38 props after the fix).
18. **Kit pieces follow the model's real proportions, not a module length.**
    A 1.4 m fence forced to a 4 m module became 2.05 m tall.
19. **Thin parts lose colour on far LODs:** check LOD colour as well as shape
    (bow limbs, fence rails and far trees passed the shape check).
20. **Palette snapping uses a perceptual distance; tint masks need narrow
    ranges.** A clean-up mask meant for meat turned an olive leaf maroon.
21. **Only a flame glows, through a mask the game controls.** Generators bake
    flames into albedo and garbage into emission. Colour-picking glow texels
    lit copper highlights and warm stone; Godot's default emission lit a
    whole lantern pole. Place a small box round the glowing part (about a
    minute per item) and let only warm, bright texels inside it glow.
22. **Archive within a day; keep only reduced archives in LFS.** Raw runs
    were 25 to 150 MB; the test batch pushed 929 MB raw against 61 MB of kept
    archives. A large LFS push failed verification with 4 parallel transfers
    and went through one at a time.
23. **After any import, `git status`.** An import overlapping another job left
    `.glb.import` files at `valid=false`, and a check then hung instead of
    failing. Restore and re-import once under the heavy lock.
24. **Count what the web build pays.** One batch of 35 props added 4.0 MiB
    (about 114 KB a prop) to the web pack: measure it every batch.
