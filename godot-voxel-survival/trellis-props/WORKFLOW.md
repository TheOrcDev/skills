# trellis-props workflow

## 1. Batch sheet

`batches/<n>/START.md`, one row per id:

| id | input | pipeline | mask | target (metres; parts that must survive) |
|---|---|---|---|---|
| crate_small | inputs/crate_small.png | 1024_cascade | auto | 0.6 x 0.4 x 0.4 m; lid, both handles |

Write `inputs/SHA256SUMS`. Estimate compute units from the last batch's
measured rate, setup included. Read the unit balance and confirm the
reserve before starting a runtime.

## 2. The notebook

1. Install the pinned dependencies (commit hashes, weights revisions).
2. Compute every mask; render one `masks.png` sheet; look at it; fix inputs
   or switch them to supplied alpha before going on.
3. For each id:
   1. `1024_cascade` once, with the raw-face guard (about 12 to 13 million
      faces on a 24 GB card);
   2. on an out-of-memory or a guard trip: record it, restart the session,
      reload the pipeline, `512` once;
   3. still failing: mark it for the other generator.
4. Export (remesh, decimate to about 80k faces, 1024 texture) to `<id>.glb`,
   a vertex-colour variant, `<id>_mask.png` and `<id>.result.json`; zip per
   id and print its sha256.
5. Teardown in `finally`: record units after, delete the runtime, unassign,
   confirm no active sessions.

## 3. Transfer

```sh
sha256sum <id>.zip                         # equals the value the notebook printed
unzip -q <id>.zip -d raw/<id>
(cd raw && sha256sum -c ../log/SHA256SUMS)
```

`RESULTS.md`:

```
id | result | pipeline used | tries | 1024 failure | raw faces | gen s | peak VRAM GB | flag
```

## 4. Raw-master review (other model)

Five rendered angles beside the reference, the input and the mask; topology
(open edges, non-manifold edges, shells, internal cavities); a PBR scan
(metallic, roughness map, emission). KEEP, WATCH or REDO per id.

## 5. Ingest

```sh
python3 tools/ingest/ingest.py archive --input raw/<id>/<id>.glb --id <id> --category <cat> --run 1
python3 tools/ingest/ingest.py ingest --input <archive>.glb --out-dir game/assets/props --id <id> \
        --category <cat> --height-m <m>
python3 tools/ingest/ingest.py check
python3 tools/ingest/ingest.py audit
python3 <skills>/trellis-props/scripts/texture_size.py --area-m2 1.8 --uv-fraction 0.62 --texels-per-m 64   # SIZE 112 density 65.7 (+2.7%)
```

`archive`: merge vertices, fix the axis convention, decimate to the archive
cap, cap textures, render four turntable previews, write `settings.json`
with an expiry date.

`ingest`: strip cavities and debris shells, weld pinholes, fill flat
undersides to the base, strip metallic-roughness and force matte; scale to
metres and ground the origin at scale 1.0; decimate into the band; unwrap;
solve the texture size; bake diffuse colour only; palette snap; write a
lossless nearest PNG and its `.import`; build the collider (grounded with the
mesh), LOD1, LOD2 and `.ingest.json` (final bounds and hash); run the Godot
import check.

`check` in the engine: unit scale, triangle budget, UVs, normals, finite
vertices, texel density, lossless import (embedded images included), ground
origin and size, collider, monotonic LODs.

Then the in-game layout scene: every new prop beside a scale character, no
overlaps, bases on the ground.

## 6. Review and ship

A release gallery scene with one framed camera per prop and a centimetre
caption. The cross-model review of the exported build checks the set of
approved ids against assets and bindings, scale, grounding, topology and
density per LOD, the live texture format, and the web pack growth. A
re-review diffs the GLB binary chunks to prove a fix touched only what it
claimed. Then the owner keeps or retakes.
