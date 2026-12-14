# wildlife-tripo workflow

## 1. Concept views

Through the image queue in [concept-art](../concept-art/WORKFLOW.md). The
front prompt starts with a fixed block, then one line for the species:

```
one full-body creature, orthographic straight front, centred, generous margin,
neutral symmetrical stance, separate every appendage in projection,
flat uniform #C8CCCF, no wall, floor, shadow or text, matte diffuse colour only, no glow
```

Side and back views use the verified front as reference: "rotate the camera
exactly 90 degrees around the same stationary creature; never mirror the
front". Gate: the provenance record names the right model for each file,
then the anatomical checks (rule 6) per view.

## 2. Input pack and the paid take

1. Three views on flat grey at matched silhouette height, a `SHA256SUMS`
   file and a proof JSON per view.
2. A manifest entry (see [references/gaits.md](references/gaits.md) for the
   manifest shape) with the quote; the key holder's runner checks spend,
   balance and ledger, submits one multiview take, writes the result record
   with the real debit, and stops on any anomaly.
3. Inspect the mesh from above and below: independent legs, every
   appendage, belly clearance, texture seams, no emission. Keep or reject;
   never repair a fused limb.

## 3. Reduce, rig, weight

```sh
tools/heavy.sh blender -b --factory-startup --python-exit-code 1 -P tools/creatures/reduce.py -- <species>
tools/heavy.sh blender -b --factory-startup --python-exit-code 1 -P tools/creatures/rig.py -- <species>
```

`--python-exit-code 1` makes a Blender exception fail the shell;
`--factory-startup` keeps user add-ons out. Calibrate the rig over a pose set
(Long Thaw used 65 poses per quadruped): posed sole markers within 1 mm,
ground clearance, turn limits, no intersections.

## 4. Clips

1. Feet from the gait sampler (gait table plus the fitted sole centres),
   solved with rigid IK; sample at 60 Hz with exact sub-frame keys at contacts
   and at the end of each attack.
2. Gates on every frame: link length within 10 micrometres of rest; slip,
   float, penetration; rotation limits; intersections; shaft bow and
   cross-section; stride and phase-window joint ranges against the species'
   reference spec. Stop on the first failing clip.
3. Export GLB at 60 Hz LINEAR, optimiser off, matte, no emission; update the
   shipped hash file.

## 5. Into the game

```sh
tools/heavy.sh tools/godot.sh --headless --import && git status --short   # no valid=false .import files
tools/heavy.sh timeout 60 tools/godot.sh --headless -s res://tests/creatures_game_path.gd   # PASS per species
```

The game-path script drives the real view (spawn, compact state, reliable
actions, death) per species. GUT samples the imported hoof height and slip on
flat ground and a slope.

## 6. Prove it

A run sheet for a release-client film: side, overhead and close-up at the
true peak frames of each action, 30, 60 and 144 fps, a hitch. Step through
it frame by frame. Then the cross-model review, with the reviewer's own
probes in the exported client.

## 7. Night and tells

- Add the species to the spawn table with its day flag; test daylight
  rejection.
- Author warning, wind-up and active per attack; gate excursion, no
  mid-wind-up collapse, distinct warning pose, visible time before impact;
  seed a zeroed wind-up that must fail.
- Sweep the real striking surface against the target capsule at reach and
  just outside it.
- Network test: late arrival, duplicate seq, stale snapshot during a
  wind-up, death latched after removal.
