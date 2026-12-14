# held-gear workflow

## 1. Selector and sockets

1. Write the selector as a pure function in `src/sim/` (headless-safe) with
   the priority list, sticky sockets, the instance cap and role-to-bone
   mapping. GUT tests: the same inputs give the same view; the cap cuts the
   lowest priority; ties break by item id.
2. Socket markers per bone the gear uses (hands, head, back, hips, chest),
   with race-file overrides (offset, direction, clearance, rotation).
3. The presenter mounts rigid meshes, fits each load out of the posed body,
   caches fits, and frees everything on unmount.

## 2. Items

For each item:

1. Read its real bounds and haft radius from the asset at its scale.
2. Place grip markers (right, left, trailed, shoulder, hang, nock) with the
   fist-centre convention.
3. Run the gear lint: worn gear not more than 2 cm inside a body capsule.
4. Run the gearfit scenario in the exported client: the hands within 1.5 cm
   of their grips in motion, from front, side and three-quarter views, with
   the floor clearance and forearm pass-through checks.

## 3. Holds and IK

A holds table: hold name to socket, which hand goes to which grip marker,
the carry pose, the elbow poles (shoulder at a walk, trailed low at a run,
work grip for swings, front hug, one-hand dangle). The clip's meta says what
the hands do; never infer it from clip names. Hand IK writes its targets
inside its own modifier from this frame's pose, then arm IK, then a
rotation-only wrist align.

## 4. Grip seats

1. For every two-handed tool, read each fist's seat round the haft from where
   the forearms come from in the ready hold (the Orc's: right +55, left -48
   degrees from knuckles-on-the-bit).
2. Bake every clip with that tool on those seats; the lint holds the tool's
   turn in each fist to 3 degrees over the clip and against the ready hold.
3. Seed: an open hand, a hand turned half round its forearm, the tool turned
   40 degrees in the fists. Each must fail.

## 5. Rule 41 trail

Run the template's test in any Godot 4.7 project, with this skill's
`templates/` and `tests/` folders copied side by side (the test loads
`../templates/trail_spring.gd`):

```sh
cp -r <skill>/templates <skill>/tests <project>/
godot --headless --path <project> --import
godot --headless --path <project> -s res://tests/test_trail_spring.gd     # TRAIL PASS
```

1. Wire [templates/trail_spring.gd](templates/trail_spring.gd) for each
   settled trailed item: `setup(item_fitted_rest, grip_local, travel_m,
   pitch_deg)` once, then each frame `update(chest_marker_global, delta)`
   returns an offset; compose `fitted_rest * offset` before hand IK.
2. Measure limits per tool from slices of the item against the posed skin
   (each race, the worst gait) and set travel and pitch clamps under them.
3. Diagnostic per race at 30, 60 and 144 fps: every item through walk, run,
   sprint, walk; ignore the first second; print one line per item and gait
   (travel, pitch, skin gap, floor, reach room, grip gap, twist) and a
   summary `TOOL_GAIT measured=<n> rigid=<k>`. Rigid must be 0 and every gap
   positive.
4. Film it. The numbers say it moves and does not penetrate; only the film
   says the timing looks like weight.

## 6. Carry

Host-authoritative carry, the carried rig following the carrier's shoulder,
squash shapes authored and ramped, gates from rule 24, a film from the front
and both sides at normal speed and at 0.25x.
