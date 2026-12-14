# trailer-pipeline rules

## Video

1. **Check each clip's first frame against its keyframe.** Mean difference
   under about 15 (8-bit); real values were 2 to 3. The video tool's
   start-frame picker auto-selected the newest asset, and one clip started
   from the wrong shot: search for the keyframe by name. A "video failed to
   load" tile was a thumbnail failure, not a failed generation.
2. **Test candidate video models on the hardest shot before batching.** On a
   hand-action shot the dearer model (24 credits a clip) beat the cheaper one
   (10): the cheaper one morphed the hand and flipped an object's direction.
3. **Trim motion defects instead of re-prompting.** A retake with "fingers
   stay open and empty" reproduced the same defect. Use the clean seconds of
   the first take, or slow or freeze that part. Keep motion prompts simple:
   "slow, simple, steady; close-up stays close; no new characters; matte, no
   glow".
4. **A credit ledger per batch:** the balance before and after and the
   arithmetic per job (14 jobs x 24 credits = 336). An unexplained gap stops
   the next batch.
5. **Consistency across shots: regenerate the keyframe from numbered
   references with roles.** When a reused clip did not match a new close-up,
   the keyframe was regenerated from the old frame (composition), the
   close-up (face) and the turnaround (costume).
6. **Work in a shared browser at human pace,** inside a lock so two agents do
   not drive it at once; no sign-ins, purchases or banner clicks by an agent.
7. **Engine footage is recorded in the exported client.** Godot's movie
   writer records the project viewport size and ignores `--resolution`; it
   writes full-range `yuvj420p` (convert to `yuv420p` with
   `scale=in_range=full:out_range=tv`); an exported client does not pass
   `--fixed-fps` to scripts, so a film tool that read it from the command
   line ran 10 s clips for 20 s. Smoke-run new film specs headless at a
   fixed 30 fps first, or actors glide against real time.

## Music

8. **Generated music never loops cleanly raw.** 0 of 10 takes looped: each
   resolved to a cadence and 1.5 to 2.7 s of dead tail. Cut on the bar grid
   and crossfade; rebuild drums on an exact grid when the tempo drifts (100 to
   600 ms over 8 bars cannot be stretched straight).
9. **Analyse each take before the edit:** length, integrated loudness, the
   drop, hit and resolution timestamps, the tail. A hard cut the generator
   will not make goes in the edit.
10. **Describe playing technique, not instruments or keys.** Naming an
    instrument or a key primed plucked instruments onto bowed and drum stems.
11. **A metric pick is not a listening pick.** A "smoothest seam" star was
    overruled by listeners several times. People hear the finalists.

## Voice and SFX

12. **A reserve-then-settle ledger for paid audio APIs.** Before each call,
    book the worst case (seconds x the dearest rate seen); after it, settle
    with the measured cost; unsettled rows block later runs until the
    account's usage numbers move. A nonce per reserve and a file lock for one
    batch at a time; retry only on 429, never on 5xx or a timeout; scrub the
    key from error bodies. On a pay-as-you-go account the subscription counter
    stays at 0: read the real usage endpoint. Sound generation measured about
    5.5 credits a second against a 12 a second estimate that had halved the
    usable budget. An adversarial review found overspends of 24 to 100
    credits through stale ledgers, lagging stats and retry loops; randomised
    stress tests (1,500 trials) now show none.
13. **Audition voices on one line; then a fixed seed, inline delivery tags
    (`[slowly]`, `[whispers]`, `[short pause]`) and alternate takes per
    line.** Measure duration, voiced span, loudness, peak and pitch range of
    each.
14. **Voice render:** cut each line at a hand-set end, a high-pass around 54
    Hz, light varispeed for weight, sine-squared fades, per-line loudness from
    -23 (whisper) to -18 LUFS, a soft knee near the top, lines placed on a
    timeline with an assert that none overlap, and a cues file (file, start,
    duration, text). To replace one line, match its loudness within 0.05 LU
    and fill its floor with room tone from the old line.
15. **SFX from a spec table:** one row per cue with two prompts, duration,
    shot and loop flag; isolated layer takes; the cost of each take saved
    beside it; a mix step (layering, offsets, a 32 Hz high-pass, loops at -27
    LUFS and one-shots at -20, sample peak at most -3 dBFS); an audit step
    (loop seam jump, peak times for sync).
16. **Negative prompts produce what they exclude.** "No birds" gave birds; "no
    crinkling" gave plastic handling noise. Rename the material instead.

## Loudness and files

17. **Cap true peak on the encoded files.** A sample-peak cap of -1.5 dBFS on
    the scratch file shipped transients at +0.9 dBTP in FLAC and +0.8 in Ogg.
    Measure each encoding with an EBU R128 meter at 4x oversampling and turn
    down until at most -1.0 dBTP; keep scratch files in float.
18. **Some generators only work at whole-second durations.** One SFX model
    returned full-scale static for 422 of 440 footsteps asked at 1.5 s
    (about -1 LUFS, true peak up to +7.3 dBTP; the other 18 were quieter
    synthetic buzz sweeps), and a loud buzz at 2.5 and 4.5
    s. Condition on `ceil(seconds)` and trim after. A take with more than 0.1%
    of samples at full scale or RMS above -12 dBFS is suspect, but that check
    misses the quieter buzz: whole seconds are the real guard.
19. **Percussive one-shots: a 5 ms lead-in and exactly one event.** A 50 ms
    trim pad left the hit 3.5 frames late at 60 fps; a shipped chop held two
    phantom extra hits.

## Review pages

20. **Every page video has two sources: VP9 WebM first, then H.264 `yuv420p`
    MP4 with `+faststart`.** One viewer could not play VP9 and another showed
    H.264 blank. Budget about 6 MB raw so a single-file page with base64 media
    stays under 8 MiB: for 50 s that was about 430 kbps VP9 plus 530 kbps
    H.264, two-pass. [scripts/page_video.sh](scripts/page_video.sh) does it.
21. **Unreleased content stays private.** Story beats, scripts and trailer
    cuts go on private pages until the owner releases them.
