---
name: matte-look
description: Builds and protects a matte, texel-lit look for a Godot 4.7 voxel game on both renderers - nearest-filtered pixel textures at one world density, one material per texel with dithered borders, lighting snapped to texel centres, a hand-written light() for flat-shaded voxel terrain, zero emission except real fire, tight bloom, natural fog and a day and night that is dark but never black - and lamps that work on the web Compatibility renderer without shader-link hitches or a permanent shadow cost. Proved with matched-view stills, still diffs against a baseline and a light-toggle verifier. Use when setting the art direction in engine, writing terrain, prop or character shaders, adding lights, lamps, fog, sky or day and night, when the web build looks different from desktop, when something glows or a lamp hitches, or when the user says "look", "lighting", "texel", "pixel art 3D", "emission", "lamp", "lantern", "fog" or "Compatibility renderer".
---

# matte-look

The look Long Thaw landed on after building three directions side by side:
low-resolution painted texels at a strict world density (32 texels per metre
on terrain and buildings, 64 on props and characters), nearest filtering,
one material per texel, flat-shaded geometry, and modern smooth light whose
direct light and shadow lookups are evaluated at the texel centre, so light
steps across the texture like paint dabs. Everything is rough and matte.
Nothing glows but fire. The air is natural: haze-grey depth fog, thin
volumetric mist, an overcast cloud layer, neutral grades with cool shadows.

The look is a set of rules that are easy to break by accident, on two
renderers that disagree. Read [RULES.md](RULES.md); the capture and
verification steps are in [WORKFLOW.md](WORKFLOW.md); shader sketches are in
[references/shaders.md](references/shaders.md). Bundled:
[scripts/still_diff.py](scripts/still_diff.py), with tests.

## Pick the direction in the engine, not in a painting

Build two or three directions as real branches of the game (Long Thaw: a
realistic PBR route, a painted-matte route and a fixed-pixel route) with the
same art-direction scenario: the same seed, time, weather, wind phase and
camera transforms, eight or so views including midnight, a cave, a slope at
noon, a forest, a lamp at night. The owner picks from release-build stills
side by side. Concept art (see [concept-art](../concept-art/SKILL.md)) sets
the mood; the engine decides what survives.

## Hard gates

1. **Matched views:** every look change is captured in the exported client
   with the art-direction scenario, on desktop (Forward+) and web
   (Compatibility), and compared with a baseline from the parent commit.
2. **Zero emission:** a test fails on `EMISSION` in any non-fire shader, on
   an emissive factor in imported models, and on clipped 255 channels in
   release stills.
3. **Lossless textures:** a test fails on any texture import that is not
   lossless or that recompresses for 3D.
4. **Midnight is in every look gate.** Dark, not black, and clouds do not
   glow.
5. **Lamps:** zero WebGL program links after the loading cover, absolute
   frame caps on web and desktop, no unlit black vegetation in the beam.
6. **"No visible change" is a still diff inside the run-to-run noise,** not
   an opinion.

## Do not

- Do not resize a tile to fit a texel density; tile it.
- Do not blend materials; dither one material per texel.
- Do not fade with alpha; use the shared Bayer dither discard.
- Do not let two systems write one environment property.
- Do not gate a web path on `OS.has_feature("web")`; check the rendering method.
- Do not judge web from desktop stills, or a lamp cost as an on/off ratio.
- Do not name or copy another game's look in prompts or docs; describe your own.

Grass, trees, wind and snow are in
[foliage-weather](../foliage-weather/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
