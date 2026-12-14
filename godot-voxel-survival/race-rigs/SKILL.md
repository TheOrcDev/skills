---
name: race-rigs
description: Builds playable humanoid races (Orc, Dwarf, Human, Elf or your own) on one shared skeleton for a Godot 4.7 game and animates them so they survive the owner's eye. Per-race bone-length profiles (never scale), a rig proportion gate on the shipped mesh, region-flooded weights, clips as functions of time solved per body, every-frame clip gates (gaits, digging, grips, fists, burial, rest pole), Blender-to-Godot parity, and the runtime layers (foot grounding, lean, hand IK, look, springs) in a fixed order. Carries the animation lessons that cost the most rework, each with its measurement. Use when adding a race or body, fitting a generated mesh to the skeleton, authoring or fixing a walk, run, dig, work, carry, jump or sit clip, when feet slide, hands sink into a coat or a tool whips in a blend, or when the user says "race", "rig", "skeleton", "animation", "walk cycle", "run", "dig", "foot IK" or "it looks stiff".
---

# race-rigs

Several races share one skeleton contract, so one clip function plays on
every body and gear, sockets and IK work the same everywhere. Bodies differ
by rest-pose joint positions only. Clips are pure functions of time in
"intent space" (hand targets, aims, feet, scaled to the body), solved per
race by a deterministic analytic solver, cleaned by a packager and judged
by a clip lint on the posed real mesh. Then the exported game proves it.

Read [RULES.md](RULES.md) before you author, capture or review any clip, for
any race: they are the motions the owner sent back, with the numbers that
fixed them. The pipeline is [WORKFLOW.md](WORKFLOW.md); the gate thresholds
with their reasons are [references/gates.md](references/gates.md). Bundled:
[scripts/glb_rest_audit.py](scripts/glb_rest_audit.py), with tests.

## The shape

```
skeleton contract (JSON)  bone names, parents, rest heads and tails, roll hints, hinge axes; versions append leaves only
profiles/<race>.json      joint offsets and length factors, lint opt-ins, keep-out envelope, grip poses, arm carriage
clips                     t -> Intent (hands, aims, feet, torso) -> analytic two-bone solver -> packager -> clip lint
export                    GLB + stress clip -> Godot import -> parity <= 1 mm -> re-export byte-identical
runtime (client only)     AnimationTree -> grip hold -> modifier chain (feet, lean, hand IK, look, springs) -> snapshot -> sockets
```

## Hard gates

1. **Proportions:** arm 31 to 37% of height, half shoulder at most 55% of
   the arm, a raised wrist at least 6% above the skull, hands meeting in
   front of the chest, measured on the shipped mesh.
2. **Skin and topology:** 1 to 4 influences, scale 1.0 everywhere, no
   weights on root or sockets, closed manifold, no fused contacts.
3. **Clip lint on the posed mesh, every frame and half frame, every race:**
   burial at most 3% of hand or forearm skin, arm core at most 4.5 cm inside,
   no tool through the body, the motion gates for its kind, no bone keyed
   near 180 degrees from rest. Every gate has a seeded clip that must fail.
4. **Parity:** Blender and Godot vertices within 1 mm on the stress clip and
   on every real clip; re-export byte-identical.
5. **Exported-client film** through the real character path, front and side,
   slow motion for runs, jumps and one work swing, looked at frame by frame
   before review, then the owner.

## Do not

- Do not scale bones or nodes for proportions.
- Do not weight by nearest surface; flood regions over the mesh.
- Do not author a run as a fast walk, or a dig as an overhead swing.
- Do not straight-blend two holds that cross the body; author the transition.
- Do not read bone poses after the frame's modifiers ran from anywhere but the snapshot.
- Do not tune a constant on one race and ship it to all; key race choices by race id.
- Do not show the owner a clip you have not stepped through yourself.

Held tools, sockets, carry and gear swing are in
[held-gear](../held-gear/SKILL.md). Creatures are in
[wildlife-tripo](../wildlife-tripo/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
