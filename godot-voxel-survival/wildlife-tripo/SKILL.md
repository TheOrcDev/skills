---
name: wildlife-tripo
description: Brings animals and night monsters into a Godot 4.7 survival game from AI-generated meshes - image-model concept views, one paid Tripo image-to-3D take under a hard money cap, decimation that keeps the generated surface, a rig fitted to that mesh from landmarks, rigid-IK procedural gaits from a gait table, every-frame contact, stride and shaft gates graded against real animal references, a 60 Hz export checked in the engine, and host-owned attack tells (warning, wind-up, active) that read on screen. Covers day animals versus night-only monsters, bosses with real joint chains, and the networking of creature actions. Use when adding a creature, animal, bird, monster or boss, fixing a gait, a foot that slides or a tell nobody can read, or when the user says "Tripo", "creature", "wildlife", "animal", "monster", "boss", "gallop", "attack tell" or "night spawn".
---

# wildlife-tripo

Creatures come from a generator, not from a modeller: an image model draws
anatomically honest views, Tripo turns them into a textured mesh, and the
pipeline never reshapes that mesh by hand. It decimates it, rigs it where its
bones really are, and drives the feet procedurally from a gait table, so a
new species is data plus a few measured landmarks. The engine then proves
the motion with the same discipline as the playable races.

Read [RULES.md](RULES.md) first; the end-to-end steps and the gait table are
in [WORKFLOW.md](WORKFLOW.md) and [references/gaits.md](references/gaits.md).

## The shape

```
concept views (front, side, back; flat grey; limbs separated) -> proof of model per file
  -> one paid multiview take (key holder only; cap, spend stop, balance floor; no retries)
  -> raw kept + run record -> reduce (UVs kept, smoothing chosen by measurement, named cuts only)
  -> rig from mesh landmarks (endpoints inside the mesh) -> region weights
  -> clips: gait table -> foot targets -> rigid IK -> 60 Hz LINEAR export, optimiser off
  -> engine: clip -> client-only springs -> foot grounding;  host owns spawns, tells and damage
```

## Hard gates

1. **Money:** every paid take under a manifest with a cap, a cumulative spend
   stop, a balance floor and zero automatic retries, run by one key holder.
2. **Provenance:** a run record beside every raw file; raw hashes re-checked
   before every rebuild; the reduced mesh within millimetres of the raw scan.
3. **Rig and skin:** rigid links (under 1 mm of length error), no knee or hock
   flips, majority-weighted vertices on every limb bone, no tail on the paws.
4. **Contact:** planted slip, float and penetration each at most 1 mm, footfall
   order matching the gait table, on flat ground and slopes, in the engine.
5. **Reads as the animal:** a numeric reference spec per gait (stride over
   height, duty factor, flight frames, joint ranges in the right phase
   window), written before the redo.
6. **Tells:** every attack has a warning, a wind-up that keeps moving and an
   active window, gated directly; a flattened attack clip must fail.

## Do not

- Do not mirror a view to fill a missing angle, or pay for a take before the views pass.
- Do not rebuild, remesh or "fix" a generated limb by hand; retake instead.
- Do not weight by height cutoffs or use lerp IK.
- Do not let animation emit damage; the host owns timing.
- Do not let anything glow: warnings are motion and sound.
- Do not spawn night monsters by day or forget them at dawn.

Concept views are made with [concept-art](../concept-art/SKILL.md); the
humanoid races are in [race-rigs](../race-rigs/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
