# concept-art workflow

## 1. The queue

```
queue/<lane>/<job>/prompt.txt                 (or <name>.prompt.txt per image)
queue/<lane>/<job>/refs/*.jpg                 JPEG, each under 1 MB
queue/<lane>/<job>/job.json                   written LAST (templates/job.json)
queue/<lane>/<job>/CLAIMED | DONE | BADJOB | REQUEUED      runner markers
queue/<lane>/<job>/out/<name>.jpg|.png|.json  image + proof record
queue/<lane>/<job>/RESULT.md                  what came out, which take won and why
```

The runner: claim (write `CLAIMED`), generate, read the tool's own step
record and check the model name for each file (reject and halt if missing),
write the image and its proof JSON, write `RESULT.md`, then `DONE`. Retakes
are new folders.

## 2. Prompt patterns

**Style block** (one per project, appended word for word):

```
<your look in two or three sentences: materials, light, palette, era>.
No text, no logos, no UI, no letterbox bars. Fill the whole frame.
Paint one single image, not a collage or a model sheet.
```

**Model sheet for image-to-3D:**

```
One <object>, <size in metres>, alone, centred, generous margin, orthographic <view>,
one connected silhouette, matte diffuse colour only, no glow, no cast shadow,
flat uniform #C8CCCF background edge to edge, no vignette or gradient, no floor.
<materials and construction, named positively>.
```

**Creature or character front:**

```
One full-body <creature>, orthographic straight front, centred, generous margin,
neutral symmetrical stance, separate every appendage in projection,
air between each adjacent ankle, count the legs: <N>.
Flat uniform #C8CCCF, no wall, floor, shadow or text. Matte diffuse colour only, no glow.
```

**Turn (with the accepted front as reference 1):**

```
Rotate the camera exactly 90 degrees around the same stationary <subject> to its left side.
Never copy or mirror reference 1. Nose at image left, exactly one near eye visible,
full body depth to the rear. Same scale, baseline and markings as reference 1.
```

**Keyframe for a trailer shot:**

```
Reference 1 = previous shot (composition). Reference 2 = turnaround (costume).
Reference 3 = close-up (face). Keep characters identical.
<shot description: camera, lens feel, action, light>. <style block>
```

**End frame for a cut:** "very dark, near black at the edges, so it can cut
to black".

## 3. Checks before anyone uses an image

1. Provenance JSON names the model.
2. For 3D input: silhouette connected, border clear, background flat (sample
   the corners), no glow, limbs counted, the view truly rotated (side: nose
   left, one eye; back: no face).
3. For the look: paired with an in-engine still from the same viewpoint.
4. Record the winner and why in `RESULT.md`.
