# The capture contract

What every QA scenario does, so a capture can be trusted by someone who did
not write it.

## Where and how it runs

- One file per scenario: `game/qa/scenarios/<name>.gd`. Lanes add scenarios
  without touching the shared runner.
- Started with `--qa=<name>` after `--` on the exported release client, in a
  real-GPU window, under the exclusive lock (`tools/capture.sh <name>`).
- The runner refuses the editor binary, `--headless` and software
  rasterisers (llvmpipe, lavapipe, SwiftShader). `--qa-smoke` runs headless
  to check that a scenario loads; it never counts as proof.

## What it does

1. **Set up the real game path.** Spawn the player through the same code a
   player uses, attach the real character view and presenter, stream the
   real world. A capture that sets bone poses or positions by hand proves
   nothing about the game.
2. **Warm up.** Shader compiles, first uploads and streaming rings are not
   the steady state: wait (Long Thaw used 1 to 5 s), then start sampling.
3. **Sample.** `qa.start_sampling()` clears samples; every frame delta goes in
   until `qa.stop_sampling()`, which happens before any still, teleport or
   scene change.
4. **Drive by simulated time.** Walks, flights and actions use seconds, not
   frame counts, so 30, 60 and 144 fps runs cover the same motion.
5. **Wait for settle before a still.** A reveal, a blend or a stage drop that
   is still moving makes a still of the wrong thing. Gate stills on a
   `settled()` check, not a frame count.
6. **Check.** Every claim is a `qa.check(name, ok, detail)` with the measured
   value in the detail. Sample counts are checks too: a gate with no samples
   fails.
7. **Write and exit.** `metrics.json` (frames, checks, adapter, renderer,
   build kind, scenario extras), `frame_times.csv`, stills; print
   `QA RESULT PASS` or `QA RESULT FAIL <n>`; exit 0 or 1.

## What the capture wrapper checks after the run

- Exit code 0 and a `QA RESULT PASS` line.
- No `SCRIPT ERROR`, `^ERROR`, segfault or crash-handler line in the log,
  except an explicit allow-list (an exact regex per known benign engine
  teardown message).
- `metrics.json`: release build, not headless, not software, frame count > 0.
- Every still is not flat: luma range above a floor (a black or white frame
  is a failed still, not a dark scene).
- `frame_stats.py` against the frame-time guard (no frame over 50 ms, p99 at
  most 25 ms by default).
- It prints one line: `CAPTURE OK: gpu=<name> frames=<n> p50=<ms> p99=<ms> max=<ms> over50ms=<n> shots=<n>`.

## Evidence

`build/capture/<scenario>/` holds the stills, `metrics.json`,
`frame_times.csv`, the log and (movie mode) the MP4 and its contact sheet.
The board FACT quotes the numbers and the path; the review re-runs it.
