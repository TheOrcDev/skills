---
name: concept-art
description: Makes every 2D image a 3D game needs - mood concepts, model sheets and turnarounds for 3D generators, keyframes for trailers, loading and menu art - with one image model (Nano Banana 3 in Long Thaw) through an immutable folder-per-job queue that proves, per file, which model made it. Fixed style blocks, numbered references with roles, counting and turnaround phrasing that stop fused limbs and mirrored views, flat key-grey sheets with no baked light or glow for 3D input, and concept art always shown beside an in-engine shot from the same view. Use when requesting concept art, character or creature turnarounds, prop sheets for image-to-3D, trailer keyframes or key art, or when the user says "concept", "turnaround", "model sheet", "reference image", "key art", "Nano Banana" or "image model".
---

# concept-art

Concept art in this pipeline is not decoration: it is the input to the 3D
generators, the reference for the look and the keyframes of the trailer. So
every image is a job with a written prompt, references and a proof of which
model made it, and every sheet meant for 3D follows rules that keep the
generator from fusing limbs, baking light into colour or inventing a mirror
image of the front.

Read [RULES.md](RULES.md); the queue and prompt patterns are in
[WORKFLOW.md](WORKFLOW.md); a job file to copy is
[templates/job.json](templates/job.json).

## One model, proven per file

Long Thaw used one image model for every 2D image and concept, with no
fallback: if it is unavailable, the queue stops and asks. A file is accepted
only when the generating tool's own step record names that model for that
exact file. Mixed models drift in style between shots and sheets; a silent
fallback is the drift nobody notices until the 3D generator sees two
different creatures.

## Hard gates

1. **Provenance per file:** the tool's step record names the model; a missing
   record rejects the file and halts the runner.
2. **Sheets for 3D:** flat key grey edge to edge, the object alone, real size
   in metres, one connected silhouette, a clear border, matte diffuse colour,
   no glow, no cast light, no steam or loose cords.
3. **Turnarounds:** camera rotated, never mirrored; side view with the nose at
   image left and one near eye; back view with no face; limbs counted.
4. **Look:** concept art is shown beside an in-engine shot from the same
   viewpoint before anyone calls a look decided.

## Do not

- Do not switch models or fall back silently.
- Do not edit a job in place; a retake is a new folder.
- Do not use negative prompts to remove things; name what is there instead.
- Do not ask for a collage or a model sheet when you need one image.
- Do not copy another game's characters, art or look; describe your own.

Sheets feed [wildlife-tripo](../wildlife-tripo/SKILL.md),
[trellis-props](../trellis-props/SKILL.md) and
[race-rigs](../race-rigs/WORKFLOW.md); keyframes feed
[trailer-pipeline](../trailer-pipeline/SKILL.md); the look is decided in the
engine by [matte-look](../matte-look/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
