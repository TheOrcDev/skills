---
name: trailer-pipeline
description: 'Makes a game''s cinematic trailer and its in-game sound with generative tools and engineering checks. Image-model keyframes from turnarounds, image-to-video clips (Flow in Long Thaw) checked against their keyframe''s first frame, music (Flow Music) analysed for its hits and tails, voice-over and SFX (ElevenLabs) through a reserve-then-settle credit ledger, loudness and true-peak targets on the encoded files, an edit cut to the music, and review pages whose videos play everywhere. The same audio rules cover game sound: a manifest that generates the runtime bank, whole-second generation, take metrics, listening review, loop seams and engine loudness targets. Use when planning or cutting a trailer, generating video clips, music, voices or sound effects, building a sound bank, or when the user says "trailer", "cinematic", "Flow", "video model", "music", "voice-over", "ElevenLabs", "SFX", "sound" or "loudness".'
---

# trailer-pipeline

A trailer made from generated clips is an edit of the clean seconds of many
takes, held together by keyframes made from the same turnarounds as the game
assets, a music bed with known hit points and voice lines placed on a
timeline. Every paid generation is logged against a budget, every clip is
checked against the frame it was meant to start from, and every audio file
is measured on the file that ships.

Read [RULES.md](RULES.md); the steps are in [WORKFLOW.md](WORKFLOW.md); the
in-game sound pipeline is in
[references/game-sound.md](references/game-sound.md). Bundled:
[scripts/page_video.sh](scripts/page_video.sh) (two-source page video:
VP9 WebM first, H.264 MP4 second), with a test.

## The shape

```
plan page: style block, locked cast, shot list with time ranges, VO script with timestamps, music sections
  -> keyframe per shot (image model, numbered references) -> image-to-video, 8 s takes
  -> per clip: first-frame check, contact sheet, keep / weak (time range) / drop
music takes -> length, LUFS, drop/hit/resolution times, tail      voice takes -> audition, seed, delivery tags, picks
SFX spec table -> takes -> mix (layering, high-pass, loudness) -> audit (seams, sync)
edit to the music's beats -> title -> two encodes for the review page -> owner
```

## Hard gates

1. **Budget:** a ledger line per batch with the balance before and after and
   the arithmetic per job; paid audio reserves the worst case before each
   call.
2. **Clips:** first frame within a small difference of its keyframe; a
   contact sheet per clip; a written verdict per clip.
3. **Audio files:** integrated loudness on target and true peak at most -1
   dBTP measured on each encoded file, not the scratch file.
4. **Review videos play everywhere:** VP9 WebM first, H.264 `yuv420p` MP4
   with `+faststart` second, inside the page's size budget.
5. **The owner says go** on the plan page before paid generation, and on the
   cut before anything is posted.

## Do not

- Do not re-prompt a motion defect again and again; trim, slow or freeze the clean part.
- Do not trust a start-frame picker that grabs the newest asset; pick by name.
- Do not use negative prompts for audio or video; they produce what they name.
- Do not cap sample peak and call it true peak.
- Do not generate fractional-second audio on a model that only works in whole seconds.
- Do not put unreleased story, lore or footage on a public page.

Keyframes come from [concept-art](../concept-art/SKILL.md); in-game footage
from the exported client via
[voxel-survival-setup](../voxel-survival-setup/WORKFLOW.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
