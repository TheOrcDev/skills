---
name: long-format-video
description: >-
  Edit OrcDev long-format YouTube videos (Longs) on Warchief: ingest Videorc
  recordings, merge clips, tight talking-head pacing, intro overlays,
  Excalidraw boards, 4K Remotion render, frame QA, and delivery to the Mac.
  Use when cutting a Long, tightening pauses, building a talking-head intro
  for a Long, putting the OrcDev avatar in a UI mockup, or when the user
  invokes /long-format-video.
---

# Long Format Video

Cut a full-length OrcDev YouTube Long on Warchief, from Videorc recordings through a verified 4K final on the Mac.

This is not [short-format-video](../short-format-video/SKILL.md). Do not crop to 9:16, do not add the vertical hook band, and do not use Shorts caption packing unless he asks for captions on the Long. This is not [talking-head-intro](../talking-head-intro/SKILL.md) alone: that skill decorates a short hook. A Long uses it for the intro, then keeps going through the demo, boards and close. Board explanation segments use [excalidraw-drawing](../excalidraw-drawing/SKILL.md). Packaging (titles, thumbnail, description) follows the youtube-script-packaging skill; thumbnails go through orcanva.

## When to use

- He asks you to edit, recut or finish a Long, or invokes `/long-format-video`.
- The footage is already recorded in Videorc, usually as numbered takes on the Mac.
- You need to tighten talking-head pauses, build the intro, hold overlays through a handoff, or put his avatar in a UI mockup.

## Rules

- **Edit and render on Warchief.** Recordings come from the Mac. Finals go back to the Mac. Do not do heavy renders or encodes on the Mac.
- **Say Videorc, never OBS.** Never show OBS.
- **His identity in UI mockups is the official @orcdev avatar**, not a text "OrcDev" label. Use the real profile photo, in the same frame style as any other person in that graphic. A caption under the photo may still say "OrcDev". Do not invent or generate a face.
- **Talking-head-only parts and the intro are cut tight.** They should feel natural and fast. Target a heard gap of about 0.15-0.25 s between phrases. Keep natural breaths. Never clip words. Detection is a map: listen, and go further if a beat still feels slow.
- **Never let a visual or UI just disappear**, especially during a pause. Hold it until a clean transition into the next shot. The beat before a line like "let me show you" is a common failure: if the overlay drops out and leaves a pause on a bare frame, hold the last group through the line and hand off on the cut to the demo.
- **Never show a black or empty frame.** Frame 0 is already picture. No fade in from black, no blank gap between takes.
- **Draw or show things only when he says them.** A name, logo or diagram appears on (or one frame after) the word that introduces it, never before. Official brand assets only. Never redraw or recolor a wordmark.
- **Excalidraw is used for explanation segments** on the on-screen board. Follow [excalidraw-drawing](../excalidraw-drawing/SKILL.md).
- **Full frame at scale 1.0 or larger.** Start unzoomed, then punch in. Never scale him below 1.0, and never add borders, bars, fills or cards around the picture.
- **Captions, if any, are white and centered.** Many Longs have no burned-in captions. If you add them, keep them off his face.
- **No em dashes** and never the word "honest" in on-screen text, notes or briefs.
- **Verify every render** by extracting frames around transitions, overlay cues and the intro-to-demo handoff.
- **Nobody posts or uploads** without an explicit yes from OrcDev. Editors never post.
- **Do not open or include** secret files such as orcanva credential dumps.

## Machines and paths

| Role | Where | What lives there |
|---|---|---|
| Record | The Mac | `~/Movies/Videorc/Recordings/` (numbered takes: `1.mp4`, `2.mp4`, `ex.mp4`, ...) |
| Edit and render | Warchief | `~/projects/short-format-videos/<id>-<slug>/` |
| Deliver | The Mac | `~/Downloads/<slug>-final.mp4`, unless he names another path |

On Warchief, keep this shape:

```
<id>-<slug>/
  BRIEF.md
  source/          # copies of the Videorc takes, never the only copy
  transcript/      # word timings you measure for this cut
  ed/              # Remotion project, EDL, overlay and board code
  finals/          # <slug>-final.mp4 and <slug>-final NOTES.md
  assets/          # official logos, the official @orcdev avatar
```

House editing root is `~/projects/short-format-videos`. Videorc recordings are 16:9, usually 3840x2160 at 30 fps. Match that. Do not ship a 1080p file from a 4K source. You may author overlays in 1080p units and render at `--scale=2`.

## Workflow

Copy this checklist and tick it off:

```
- [ ] 1 Set up the project on Warchief
- [ ] 2 Ingest and transcribe the clips
- [ ] 3 Build the EDL: trim, join, tighten pauses
- [ ] 4 Build the intro overlays
- [ ] 5 Build boards, demo overlays and punch-ins
- [ ] 6 Render the 4K final on Warchief
- [ ] 7 Frame QA around every transition
- [ ] 8 Write NOTES and copy the final to the Mac. Do not post.
```

### 1. Set up on Warchief

Create the project folder above. Copy the takes from the Mac into `source/`. Do not treat the Warchief copy as the only original. Probe every file with `ffprobe` (size, fps, duration, frame count, audio rate). Confirm they are Videorc recordings, not some other tool.

If a coordinator is dispatching the cut, start **one editor per Long** on Warchief. The editor works only in that project folder, follows this skill, and never posts. Do not touch a render another editor is already writing. If a recut is in flight, wait or take a new output name; never overwrite a live encode.

### 2. Ingest and transcribe

These are often consecutive parts of one Long: talking-head hook, talking-head intro, screen demo, tighter talking-head, Excalidraw board, more demo, close. Get the order from him or from the recording numbers, and write it in `BRIEF.md`.

Re-transcribe with word timestamps before you place any graphic or cut a pause. Videorc's own `.srt` is a hint, not the source of truth (it can double a word or drift). Whole-file whisper times can drift across long silences; transcribe speech islands separately and check onsets against an amplitude envelope. House helper: `~/projects/short-format-videos/tools/transcribe.py`. Spell product names correctly. Whisper mistakes never ship.

Mark each clip as **talking-head-only**, **screen-share**, or **board**. Pacing rules differ.

### 3. Clip merge and pacing pass

Build an EDL in source seconds, then recut from that, not by stacking one-off ffmpeg trims you cannot retime.

**Joins between takes.** Start the Long on his first spoken word, not on dead air. End shortly after the last line. At every join, cut about 0.10-0.13 s after his last word, and bring the next take in about 0.08-0.11 s before its first word. Frame-round outward so no word is shortened. The heard pause lands around 0.19-0.23 s. Hard cuts in silence only. Put a short 2-3 frame audio fade on each cut so there are no clicks.

**Silences inside clips.** On talking-head-only parts and the intro, tighten every pause that feels like dead air. A good starting map is: find gaps of about 0.28 s or more at -42 dBFS, then walk each edge through anything above -48 dBFS so a soft "s", "h" or "f" still counts as the word. Leave about 0.20 s (0.15-0.25 s). A 0.33 s floor is too high: it leaves mid-length pauses that still feel slow. Do not only follow a threshold. Listen to the take. Drop a real false start or repeated word only when you can hear it, never because an srt shows it twice.

**Screen-share is different.** Leave a pause if the page itself changes across it (scroll, click, navigation). A cut there makes the page teleport. Measure a picture change with the facecam masked if you need a check, then still watch the frames. If you leave a long beat, say why in NOTES.

Use [scripts/tighten-pauses.py](scripts/tighten-pauses.py) to map pauses and, if you want, to bake a **review** cut:

```bash
python3 scripts/tighten-pauses.py source/4.mp4 --json work/pauses-4.json
python3 scripts/tighten-pauses.py source/4.mp4 --apply work/review-4.mp4
```

The review file is for listening. The Long itself is recut in the EDL so overlays can retime with it. After any EDL change, snap cue words that sat inside a removed pause **forward** to the first kept frame after that pause, so nothing appears before its word.

### 4. Intro build

Follow [talking-head-intro](../talking-head-intro/SKILL.md) for the hook and intro: transcribe first, one explaining visual per spoken line, official marks, stay in the negative space, match source resolution, copy the audio on the same boundaries as the EDL.

The no-cut default in that skill yields when he wants a tight intro. Apply the pacing rules above to the intro as well, not only to later talking-head chapters.

Hold the last intro group through the handoff line ("let me show you" or similar) until the cut into the demo. Do not clear the UI, sit on a bare talking-head pause, then start the screen share.

### 5. Overlays, boards and punch-ins

- Show a thing only when he says it. Groups may leave in a natural pause, but they must not vanish and leave an empty beat.
- Groups that end at a cut hold to the cut and leave over its last few frames.
- Boards use [excalidraw-drawing](../excalidraw-drawing/SKILL.md): the drawing appears as he explains it, composited over the footage.
- In any graphic that needs to show him (a "who works where" row, a chat "You" avatar, a byline), use the official @orcdev profile picture, not the word "OrcDev" alone.
- Punch-ins only, from scale 1.0 up (about 1.08-1.15 is plenty). Start unzoomed. Never shrink the frame to make room for type; move the type.
- Keep overlays off his face, hair, hands, mic and shirt mark. Measure keep-out zones on the real frames of this take.
- On-screen words are only words he says, plus official product names at the moment he names them. No invented numbers, no URL on screen unless he asks, no "not sponsored" text unless the brief asks for it.
- SFX are optional. If you use any, keep them well under his voice (about 20-30% volume). No SFX is a valid choice.

### 6. Render

Remotion (React) is the house editor for overlays, boards and the EDL timeline. Use a headless Chrome from `npx remotion browser ensure`, not system Chrome. Composite with ffmpeg when a transparent overlay sits on untouched footage.

Deliverable:

- 16:9, source resolution (3840x2160 for his 4K takes), source frame rate
- H.264 High, yuv420p, BT.709, AAC 48 kHz, `faststart`
- Integrated loudness about **-14 LUFS**, true peak under about -1.5 dBTP. Normalize the merged voice only if needed. Do not otherwise process his voice.
- Write `finals/<slug>-final.mp4` on Warchief. Do not leave the only copy inside `ed/work`.

### 7. Frame QA

Before you call the cut done, look at real frames, not only the timeline.

- Extract a contact strip around every join, every silence cut, every overlay cue, and the intro-to-demo handoff, with [scripts/extract-transition-frames.sh](scripts/extract-transition-frames.sh):

```bash
scripts/extract-transition-frames.sh finals/<slug>-final.mp4 finals/review 12.4 48.0 73.2
```

- Confirm: no black or empty frame, no overlay disappearing early, no word clipped, no name or logo before its word, no overlay on his face, avatar (not a text label) where he should appear, audio aligned at 0 ms on the cuts you can measure.
- Probe the final: width, height, fps, frame count, duration, audio rate, loudness. Put the numbers in NOTES. Do not invent them.
- If he asked how much shorter the cut is, report the new duration against the previous final, from probed numbers.

### 8. NOTES and delivery

Write `finals/<slug>-final NOTES.md` with:

- Clip order and what each clip is (talking-head, screen-share, board)
- Cuts: before and after heard pauses for every join and every inside-clip silence you tightened, plus any beat you left long and why
- Overlay cue table (the starting word and the visual, not a list of clocks to copy next time)
- Avatar and official asset paths
- Render settings, probed duration and loudness
- How to rebuild

Copy the verified file to the Mac path he named, default `~/Downloads/<slug>-final.mp4`. He often deletes the previous Mac copy and says to put the new one there, so do not rely on the old file still existing. If `rsync` to `Downloads` is blocked, stream the copy another way, then verify size and duration on the Mac match Warchief. Send him a frame from a changed beat (avatar, handoff, a tightened pause) so he can check it.

Do not post, upload, schedule or publish the Long.

## Packaging

When the cut is ready to package, or when he asks for titles and a thumbnail, follow the youtube-script-packaging skill:

- Give **5 title variations**, then mark a recommended pick. Keep the usual labels in the mix: Question, Bold, Hooky, Ragebait, plus one more alternate.
- The thumbnail goes through **orcanva**. Do not open credential files to do that.
- Script language, description, X post and tags follow that skill. Never invent numbers or links. Never use the word "honest". No em dashes.
- Longs open with stacked short questions and no preamble, as that skill describes, unless he has already recorded a different hook.
- Save the package as a Draft. Never publish without his yes.

## Helper scripts

| Script | What it does |
|---|---|
| [scripts/tighten-pauses.py](scripts/tighten-pauses.py) | Maps speech islands and tightenable pauses; optional review cut with 2-frame audio fades |
| [scripts/extract-transition-frames.sh](scripts/extract-transition-frames.sh) | Writes 5 frames and a contact sheet around each transition time |

Both are helpers. The EDL, the Remotion project and your ears are the source of truth.

## House voice reminders

- Casual talk-to-camera voice in any new lines you draft. No hustle-bro lines.
- shadcn is a system, not a library.
- When TanStack AI is covered, include the Neon adapter link (he built it). If the URL is not verified, use `[ADD LINK]`.
