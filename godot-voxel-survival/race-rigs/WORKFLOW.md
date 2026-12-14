# race-rigs workflow

Tools are run headless: `blender -b <file> --factory-startup --python-exit-code 1 -P <tool> -- <args>`
under `tools/heavy.sh`. Every tool prints one `<TAG> PASS|FAIL` line and exits
non-zero on failure.

## 1. The contract (once)

Write the skeleton contract JSON: `{id, version, height_m, rest_pose,
bones[{name, parent, head, tail, z, deform, since}], mirror, skin_rules}`.
Left bones once, mirrored by the loader (roll hint included). Socket bones
(`prop_hand_l`, `prop_hand_r`, `prop_head`, `prop_back`), a root with no
skin for navigation, secondary chains for cloth and hair. Post it as a board
`CONTRACT` and get ACKs from the gameplay and QA lanes.

## 2. A new race body (generated mesh route)

1. **Views.** Front, side and back orthographic turnarounds at one scale,
   shared crown and sole lines, flat background (see
   [concept-art](../concept-art/SKILL.md)). Reject fused limbs, missing
   fingertips, merged gear and hidden soles before you fit anything; inspect
   the textured mesh from every side and from below.
2. **Measure.** Ortho sheets on a cm grid with an X-ray; place joints inside
   the mesh per side (sole, ankle, knee, hip, shoulder, elbow, palm, thumb,
   eye) into `<race>/joints.json`; turn them into `profiles/<race>.json`
   (offsets only).
3. **Proportion gate** before any clip: arm over height, half shoulder over
   arm, overhead reach over skull height, hands meeting in front.
4. **Build the body:** re-surface and decimate to budget (never rebuild by
   hand), region-flood weights, keep every face within two bones, mittens or
   fingers, body capsules, mirrored.
5. **Paint** onto texel-grid UVs; check vertex colours are real.
6. **Lint:** topology, then skin.
7. **Fit the keep-out envelope,** grip poses (per finger, per tool kind) and
   arm carriage into the profile.

## 3. Clips

```sh
tools/heavy.sh blender -b art/<race>.blend -P tools/characters/bake_clips.py -- --only walk,run --save
tools/heavy.sh blender -b art/<race>.blend -P tools/characters/lint_clips.py      # LINT_CLIPS PASS|FAIL
tools/heavy.sh blender -b -P tools/characters/lint_seeded.py                       # every seed fails, the control passes
python3 tools/characters/report_diff.py --ref origin/main                          # only the metrics that changed
python3 <skills>/race-rigs/scripts/glb_rest_audit.py game/assets/characters/<race>.glb --pole-deg 0.15 # REST_AUDIT PASS|FAIL
```

- A scratch bake never writes tracked reports; park scratch copies in a
  git-ignored `build/`, never `/tmp`.
- Tuning while the lock is busy: read the clip offline from its function plus
  a pure-Python FK; when the lint says "shaft N cm into body", run one probe
  that prints the nearest triangle's dominant bone per frame before changing
  keys; put bake, lint, probes and strips in one heavy turn with many
  variants; diff the GLB before and after and say exactly which clips changed.

## 4. Export and parity

```sh
tools/characters/import_check.sh <race>          # export with stress clip -> Godot import -> parity <= 1 mm
tools/characters/import_check.sh --check-only    # re-export and re-paint to build/, fail if they differ from git
```

The importer settings (animation optimiser off, keep socket position tracks,
the bone map) are pinned by a script; the stress clip never ships.

## 5. Into the game

1. Sync clip meta (speeds, cycles, loops, seat heights, grips, holds) into the
   runtime race file with a script; never hand-edit it.
2. The runtime rig is built in code from the race file (client only):
   - AnimationTree: locomotion blend space by ground speed (rates synced to one
     period), seat chain, life states, jump phases, an action one-shot (never a
     zero fade), filtered upper-body layers with their own ramps, slope clips;
   - grip hold, then wrist spring, on `mixer_applied`;
   - modifiers in child order: foot grounding pre, leg IK, foot grounding post,
     body lean, hand IK (targets written from this frame's pose), arm IK,
     rotation-only hand copy, look-at, spring bones;
   - the final-pose snapshot on `modification_processed`;
   - bone attachments and marker sockets for gear.
3. Headless runtime checks with timeouts (reuse, view, look, gear lint, gait
   per race, work per race) in one script ending `CHARACTERS_CHECK PASS`.

## 6. Prove it

```sh
tools/heavy.sh tools/test.sh
tools/capture.sh animfeel        # slide <= 3 cm with >= 20 planted pairs, every race
tools/capture.sh stairfit        # > 40 planted samples, 0 over 3 cm penetration
tools/capture.sh <film> --mode=movie --fps=30
tools/contact_sheet.sh build/capture/<film>-movie/movie.mp4
```

Film shots as data: front, side and three-quarter; a close shot of each tool
action; hand close-ups; 0.25x slow motion of the run, the jump and one swing.
Smoke-run each film spec headless at a fixed 30 fps first. Look at every
frame, then the cross-model review, then the owner.

Asset status: `candidate -> lint-pass -> exported visual review -> owner accepted`.
