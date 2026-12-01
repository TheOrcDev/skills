---
name: logo-reveal
description: >-
  Build a 16:9 liquid-chrome logo reveal / motion ident in Remotion with
  one raymarched GLSL shader: liquid exploration, breakup into blobs, liquid
  gathering into the mark, a resolve on the official logo file, then a word
  lockup that holds. Use when asked for a logo reveal, motion ident, logo
  sting, "liquid metal" or "chrome" intro for a brand, or when the user
  invokes /logo-reveal.
---

# Logo Reveal (liquid chrome ident)

Built from the first Videorc ident (2026-12-01).

A short ident on pure black: monochrome liquid metal that becomes the official mark, then a clean icon + word lockup. Modelled on the structure of Evil Rabbit's Vercel X reveal. The whole 3D part is a single fragment shader rendered by Remotion's headless shell on the GPU, so there is no 3D package, sim cache or plugin, and every frame is a pure function of the frame number.

This is not [short-format-video](../short-format-video/SKILL.md) (vertical talking-head Shorts), not [talking-head-intro](../talking-head-intro/SKILL.md) (overlays on a take), and not a fluid simulation.

## When to use

- A brand ident, logo reveal or logo sting, 16:9 (a 9:16 variant is a camera and lockup change).
- A reference that is "liquid metal / chrome becomes the logo".
- He says "logo reveal", "motion ident", or invokes `/logo-reveal`.

## Rules

- **Official mark only.** Use the official logo file (app icon, press kit SVG). Never redraw, trace or invent a mark. Material passes over the official artwork (bump relief from its luminance, chrome shading) are fine as a transition; the sequence must **end on the exact official pixels** (hand off to the flat file at identical bounds).
- **Brand colour only where the mark already has it.** Monochrome chrome and white on pure black. For Videorc, red only where the eyes are red in the icon.
- **Cue stages from the reference's structure, not its clock.** Explore, breakup, gather, resolve, lockup that holds. Proportions roughly 23 / 23 / 12 / 15 / 27 % of the length.
- **No extra copy.** No tagline, URL, captions, hashtags, badges or creator name unless the brief asks. Say Videorc, never OBS. No em dashes, and none of the banned words in the short-format-video RULES.md.
- **Sound is optional and quiet.** A designed bed that dies before the lockup (hold in silence), SFX at `SFX_GAIN = 0.25`. Measure stems with ebur128.
- **Look at the frames.** Every stage gets checked next to the matching reference keyframe on a side-by-side sheet before delivery.
- **Never post or upload.**

## How it works

One SDF scene, raymarched per pixel (150 steps, plus a 44-step reflection bounce):

| Stage | SDF |
|---|---|
| Explore | Wavy sheet `abs(z - h(x,y)) - thickness`, holes cut where a slow noise drops under a threshold, thicker along hole edges (surface tension rims). Close camera on a Catmull-Rom path. |
| Breakup | Raise the hole threshold and the thickness: the sheet erodes into islands. 16 metaballs as **round cones** from now to 11 frames ago (drips, stretch), blended with smooth-min `k ≈ 0.85` (bridges that snap). One blob briefly morphs to the mark's outline (foreshadow). |
| Gather | The mark as an extruded slab with the official outline (measured from the PNG alpha), filled bottom-up with `smax(slab, y - wavyLevel)`, tilted. Blobs converge and shrink into it. Puddles on the face from a noise height-field. |
| Resolve | Puddles drain. Front face = chrome with bump normals from the official PNG's luminance, lit by a key that sweeps once while the environment rotation settles. Then the brand colour (eyes) leads, the official colours fade in, one sheen pass, the slab turns face-on. |
| Lockup | Shrink the slab to lockup size, crossfade (6 frames) to the flat official PNG at exactly the same pixels, slide it aside while the word arrives letter by letter. Hold ~4-5 s. |

Chrome is all environment: black studio, overhead softbox, thin vertical strips, a dim card behind the camera, two narrow verticals near the axis (they draw the relief face-on), a soft key. Fresnel `0.58 + 0.42 (1 - n.v)^5`, one-sample AO, `1 - exp(-1.15 x)` tone map, grain only on lit pixels so black stays black.

## Template

`template/` holds the working Videorc project sources:

- `src/shader.ts`: the full shader (scene, environment, shading, icon face)
- `src/timeline.ts`: stage frames, camera keys, blob choreography, every uniform per frame
- `src/LiquidGL.tsx`: WebGL2 canvas for Remotion (texture upload, strip drawing, 2x supersampling)
- `src/Reveal.tsx`, `src/index.tsx`: composition, hand-off to the PNG, word lockup
- `scripts/stills.mjs`: bundle once, `renderStill` a list of frames, contact sheet (the tuning loop)
- `scripts/sound.mjs`: synthesised score + SFX stems on the same stage frames
- `scripts/build.mjs`: full render (ProRes HQ, muted) + ffmpeg finish + checks + side-by-side sheet
- `package.json`, `remotion.config.ts`, `tsconfig.json`

To use it for another brand, change the logo file name (`staticFile("videorc-logo-1024.png")` in `src/LiquidGL.tsx` and `src/Reveal.tsx`), the lockup word (`WORD` in `src/Reveal.tsx`), and the mark's outline in `src/shader.ts` and `src/timeline.ts` (step 2 below).

## Workflow

1. **Study the reference.** Extract keyframes and two `tile=4x4` sheets (`fps=1.6` over the middle, `fps=4` over the resolve). Write down the stages and what the material does in each. Measure the end lockup bounds (luma > 128) and the audio profile (RMS per 0.5 s, ebur128).
2. **Measure the official mark.** From the PNG alpha: tile bounds, corner radius (`(diagonal hit - corner) / (1 - 1/sqrt 2)`). Check the file against the shipped app or live site (a repo copy can be stale). For a non-square mark, write its 2D SDF (polygon) or bake a signed distance texture from the official SVG.
3. **Set up.** `npm install` the template's deps, `npx remotion browser ensure`. Put the logo in `public/`. Remotion's bundler does not follow symlinks: copy it.
4. **Tune by stills at 1x** (`node scripts/stills.mjs 1 0 60 120 ...`, ~0.15 s per frame). One stage at a time. Typical fixes from v1:
   - Stage 1 too zoomed and smeary: the feature size must give 2-4 holes per frame; a gyroid lattice reads as a busy sponge, a holed sheet reads as the reference's membrane.
   - Blobs look like ball bearings: add round-cone tails, raise `k`, add a low-frequency wobble.
   - Relief too dark: the environment had rotated away from the slab. Ease the rotation to a fixed orientation for the resolve.
5. **Check the hand-off numerically.** Render the last 3D frame and the first 2D frame and compare luma > 20 bounds. They must be identical.
6. **Build.** `NAME=<brand>-logo-reveal OUT_DIR=<delivery folder> REF_DIR=<reference folder> node scripts/build.mjs` (all optional; defaults to `out/logo-reveal.mp4`, and `PREVIEW_DIR` also copies the sheet and end frame there): 2x supersampled render on the GPU (`chromiumOptions: { gl: "angle" }`, ~2-4 min for 720 frames), sound stems, ffmpeg finish (H.264 High yuv420p tv range, AAC 48 kHz, faststart), checks.json, frames and `out/side-by-side.jpg` (reference keyframe left, ours right, one row per stage).
7. **Write `out/NOTES.md`** (assets and where they came from, checks) and a `TECHNIQUE.md` if the method changed.

## Gotchas

- `useLayoutEffect` draw + `preserveDrawingBuffer: true` + `gl.finish()`, one `delayRender` for context + texture. Draw in scissor strips with `gl.flush()` so no GPU job trips a watchdog.
- Upload the logo with `UNPACK_PREMULTIPLY_ALPHA_WEBGL false` and `UNPACK_COLORSPACE_CONVERSION_WEBGL NONE`, or the colours drift from the file.
- Pass `chromiumOptions` to `openBrowser`, `selectComposition`, `renderStill` and `renderMedia` alike.
- zsh eats `$i:l` in `"[$i:v]..."` filter strings (the `:l` modifier). Write `${i}`.
- `measureText` from `@remotion/layout-utils` centred the lockup correctly with Inter from `@remotion/google-fonts`; verify by measuring the final frame's bounds (centre x must be 960).
- Synthesising sound outside Remotion avoids the 43 ms AAC lag fix entirely.

## Limits

Not a fluid sim: no momentum, crowns or real dripping, and 16 metaballs cannot match a sim's splash density. For a closer match, render a short FLIP sim (Blender Mantaflow or Houdini) to an image sequence and composite it in Remotion before the same hand-off.
