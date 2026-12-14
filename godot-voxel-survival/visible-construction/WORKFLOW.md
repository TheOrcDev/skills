# visible-construction workflow

## 1. The size standard

Write the numbers into the design doc and into
[scripts/size_standard_lint.py](scripts/size_standard_lint.py) (edit the
constants at the top). Measure your smallest and largest bodies first: the
widest head, the tallest hunched height, the longest four-legged body.

```sh
python3 <skills>/visible-construction/scripts/size_standard_lint.py game/content/parts       # LINT OK n parts | LINT ERROR ...
python3 -m unittest discover -s tests -v                       # the lint's own tests
```

## 2. The first kit, as code

A headless Blender script builds box placeholders to the standard, marks
sockets, colliders, footprint, rooms, slots (with alternative positions),
keep zones, stations and seats, and writes `.glb` plus part and building
JSON. Commit the script and the `.blend`. Re-importing must leave no diff.

## 3. The sim (headless-safe)

1. `validate_placement(building, centre, rot_y) -> {ok, reason, target_y, height_diff, slope_deg}`.
2. Host request: resolve the sender, rate-limit, re-validate, allocate a seq,
   emit the Flatten op through the op log, register the protection box
   ([templates/protection_volumes.gd](templates/protection_volumes.gd)),
   write the site record.
3. Deposits: credit x100, take only what the deficit needs, track actuals per
   player and stage, persist the losing side first.
4. Labour, stage completion, deconstruct with refunds from actuals.
5. GUT: partial and bulk deposits, out-of-order materials, credit and labour,
   rewind and reload, a crash between deposit and save, protected dig refused
   at 30 degrees and at radius plus band.

The protection template's test loads `../templates/protection_volumes.gd`,
so copy this skill's `templates/` and `tests/` folders side by side into a
Godot 4.7 project (a throwaway one is fine) and run it there:

```sh
cp -r <skills>/visible-construction/templates <skills>/visible-construction/tests <project>/
godot --headless --path <project> --import
godot --headless --path <project> -s res://tests/test_protection_volumes.gd   # PROTECTION PASS
```

## 4. Prove the placeholder kit in the exported client

```sh
tools/capture.sh build            # dig, forage, place hut, place a 4-stage house across a chunk corner,
                                  # deposit held logs stage by stage, walk through the door, climb the stair,
                                  # protected dig refused, seam dig works, cold reload hashes equal, 0 frames > 50 ms
tools/capture.sh catalogue-fit    # every collider band through every door and up every stair, fully furnished
```

Then the same climb against the exported dedicated server: zero position
corrections.

## 5. Production art (optional)

1. Reference images per master (see [concept-art](../concept-art/SKILL.md)).
2. Generate masters (see [trellis-props](../trellis-props/SKILL.md) for the
   generation and ingest rules); cleanup-only preparation with a provenance
   manifest.
3. Dry fit off-engine with the negative suite; a cross-model review of the
   dry assemblies before import.
4. Reduce: atlas onto shared pages, decimate with joint corners and tread
   samples locked, pack fresh buffers with UV2 carrying the credit track and
   order, import with automatic LODs, lightmap unwrap and mesh compression
   off.
5. Budget check on the final bytes.

## 6. Visible construction

1. The site view resolves stage transforms through the shared socket-chain
   function, behind a default-off flag, with the old presenter as fallback.
2. Credit to pieces (sketch in [references/data.md](references/data.md)).
3. Lowering in the shader: hang height, ease-in fall, small rebound, lift
   monotonic between consecutive pieces; pegs lower, align and drive; chips
   fly, land, rest, shrink, retire.
4. Run the offline swept check over the whole descent at 30 and 60 Hz,
   commit its output, and let a test compare it with the runtime data.
5. Shader text test (no emission, discard, dither, alpha; rough enough).

## 7. The builder

Through `piece_consumer`: grips on real faces, planted steps, sprung sway, a
stowed mallet on a socket. Gates every frame, three axes, 30 and 60 fps, all
phases including withdrawal, wired into `tools/test.sh` with an exact pass
line.

## 8. Film and review

Live exclusive capture for metrics; a separate fixed-fps movie for the film
(settled stage views, walking through, one continuous wide take). Step
through every frame. Cross-model review until PASS. Then grow by family:
small outbuildings, workshops, barn, then tower, cellar, hall.
