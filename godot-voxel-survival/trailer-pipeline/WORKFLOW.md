# trailer-pipeline workflow

## 1. Plan page (owner says go before any paid generation)

- The style block and the locked cast (each with its turnaround).
- The shot list: number, time range, camera, action, keyframe source.
- The voice-over script with timestamps.
- The music prompt with time-coded sections (intro, build, drop, resolve).
- A budget per tool, with the current balances.
- "Change it" and "Go" choices.

## 2. Keyframes

One image-model keyframe per shot from the turnarounds, with numbered
references and roles (see [concept-art](../concept-art/WORKFLOW.md)). The
last frame before a cut to black: "very dark, near black at the edges".

## 3. Clips

Image-to-video at the tool's best setting for the hardest shot (720p, 16:9,
8 s takes in Long Thaw: 1280 x 720 at 24 fps, 192 frames, with an audio
track to mute). For each clip:

```sh
# first frame vs keyframe: mean absolute difference (8-bit)
ffmpeg -v error -i clip.mp4 -frames:v 1 -y first.png
python3 <skills>/matte-look/scripts/still_diff.py keyframe.png first.png    # resize both to one size first
<skills>/voxel-survival-setup/scripts/contact_sheet.sh clip.mp4 clip-sheet.jpg 4 2
```

Write one note per clip: keep, weak (with the usable time range), or not for
the edit. Ledger line after the batch.

## 4. Music

Takes from the music tool (instrumental, a sound description, no length
control). Per take:

```sh
ffmpeg -hide_banner -i take.wav -af ebur128=peak=true -f null - 2>&1 | tail -12   # integrated LUFS, true peak
```

and mark the drop, hits, resolution and the start of the tail by ear and
waveform. The edit cuts to these.

## 5. Voice

1. Audition two voices on line 1; pick by ear, then lock the voice and seed.
2. Generate each line with delivery tags and two alternates; reserve before
   each call, settle after.
3. Render: hand-set ends, high-pass, varispeed, fades, per-line loudness,
   timeline placement with an overlap assert, `cues.json`.

## 6. SFX

Spec table (cue, two prompts, duration, shot, loop) -> takes (whole seconds
on models that need it) -> `mix` -> `audit`. Cost saved beside each take.

## 7. The edit

Cut to the music's beats; slow some clips to 0.85 to 0.9x; voice on its cue
times; title at the end. Export a master, then the page encodes:

```sh
<skills>/trailer-pipeline/scripts/page_video.sh master.mov review/trailer 900k      # trailer.webm (VP9) + trailer.mp4 (H.264 yuv420p, faststart)
```

```html
<video controls playsinline preload="metadata">
  <source src="trailer.webm" type="video/webm">
  <source src="trailer.mp4" type="video/mp4">
</video>
```

## 8. Owner review

A private page with the cut, the plan beside it, each clip's verdict and the
spend. Posting anywhere public waits for an explicit yes.
