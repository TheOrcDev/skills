---
name: trellis-props
description: Turns concept images into game-ready props for a Godot 4.7 voxel survival game with TRELLIS.2 on Colab (chunky wood and stone) or Tripo (thin, woven and multi-part things), through one shared ingest with the same gates for every source. Covers the batch rules that saved a Colab run - pin everything, one seed, every mask inspected on one sheet before any reconstruction, a raw-face guard against GPU memory, a session restart after any CUDA out-of-memory before the single fallback, compute units budgeted like money, checksums twice - then a raw-master review (KEEP, WATCH, REDO) before ingest, and an ingest that scales, grounds, decimates into a category band, bakes to a texel density, snaps to the palette, builds LODs and colliders and imports textures uncompressed. Use when generating props, tools, furniture, rocks, plants or building masters, running a TRELLIS or Tripo batch, ingesting generated meshes, or when the user says "TRELLIS", "Colab", "props", "image to 3D", "ingest", "decimate" or "asset batch".
---

# trellis-props

Generated meshes arrive wrong in the same five ways every time: a unit cube
instead of real size, buried halfway under y = 0, 40 times over budget, with
corrupt metallic PBR, and full of internal skins and floating shells. The
value is not the generator; it is the batch discipline before it and the
ingest after it, which turn a raw master into a prop the game can afford,
that sits on the ground, matches the look and survives the web build.

Read [RULES.md](RULES.md); the Colab batch and the ingest steps are in
[WORKFLOW.md](WORKFLOW.md). Bundled:
[scripts/texture_size.py](scripts/texture_size.py) (texture size for a
texel density, in 8 px steps), with tests.

## Routing

| Shape | Generator | Why |
|---|---|---|
| Chunky wood, stone, barrels, crates, boulders | TRELLIS.2 on Colab | cheap per item, good solid volumes |
| Thin, woven, multi-part, flaky, needle foliage | Tripo (paid, key holder) | TRELLIS bridged thin flakes into slabs, broke needles into 206 shells, cratered simple bars |
| Sparse plants and shrubs | Tripo with three views | one picture gives a flat crown |
| Anything a reconstruction keeps failing | the other generator | never hand-model a fix |

## The shape

```
concept (flat grey, object alone, real size in metres) -> input sheet + SHA256SUMS
TRELLIS batch: pins, seed 1, masks -> one sheet -> inspect -> per id: 1024_cascade once (face guard) -> restart on OOM -> 512 once
  -> per-id zip + result.json + sha256 -> teardown, units recorded
raw-master review (5 angles, topology, PBR scan): KEEP / WATCH / REDO
ingest (same for every source): clean -> scale + ground -> band decimate -> unwrap -> bake at texel density
  -> palette snap -> lossless nearest texture -> collider (grounded) -> LODs -> .ingest.json -> Godot check
```

## Hard gates

1. **Every mask inspected on one sheet before any reconstruction.**
2. **Raw-master review before ingest;** only KEEP and WATCH items go in.
3. **Category band:** triangles in band, texel density within 15% at every
   LOD, monotonic LODs, collider grounded with the mesh, origin and size
   right.
4. **Textures uncompressed in the engine, including those embedded in a
   GLB,** proven by a live probe against the PNG.
5. **Matte:** metallic 0, roughness about 0.9, no emission except a masked
   flame.
6. **In-game layout check:** no overlaps, base within 5 cm of the ground,
   next to a scale character.

## Do not

- Do not reconstruct before the masks pass.
- Do not retry a fallback in the same process after a CUDA out-of-memory.
- Do not buy compute units mid-batch or leave a GPU runtime assigned.
- Do not treat raw generator output as a game asset.
- Do not pick texture sizes in powers of two for a pixel look.
- Do not fix a bad reconstruction by hand.

Concept images come from [concept-art](../concept-art/SKILL.md); building
masters feed [visible-construction](../visible-construction/SKILL.md); trees
feed [foliage-weather](../foliage-weather/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
