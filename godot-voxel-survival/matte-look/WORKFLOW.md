# matte-look workflow

## 1. Plan with matched views and a budget

Fix the seed, the time of day, the weather, the wind phase and every camera
transform. List the views (Long Thaw used eight art-direction shots plus
feature views: a lamp in a cave, a 45 degree slope at night, meadow at eye
and knee height, a look-down). State the budget per feature in milliseconds
and frame-time percent before writing code.

## 2. Baseline on a clean parent

```sh
git worktree add ../<game>-baseline <parent-sha>
# copy a new fixture scenario into the baseline if it did not exist there
(cd ../<game>-baseline && tools/capture.sh artdir --res=1920x1080)
```

Keep the baseline frames for good.

## 3. Implement a slice

- Shared includes (texel snap, dither, wind, snow) get a CPU mirror and unit
  tests; constants are kept in step with a comment saying so.
- New shader globals are declared in `project.godot` and pushed by exactly
  one module (see the table in
  [foliage-weather](../foliage-weather/references/globals.md)).
- Source lints as tests: no `EMISSION` outside fire, lossless imports, no
  second writer of an environment property.

## 4. Fast gates

```sh
tools/godot.sh --headless -s res://addons/gut/gut_cmdln.gd -gdir=res://test -gselect=look -gexit
tools/heavy.sh tools/shader_check.sh        # every look shader under forward_plus AND gl_compatibility
python3 tools/look/paint_tiles.py && git diff --exit-code art/tiles   # deterministic tiles
```

The shader check is a short run that loads each shader under each rendering
method and fails on any `ERROR` line or a missing marker. A 10-frame
windowed run under `heavy.sh` is enough; it needs no exclusive hold.

## 5. Full suite, exports, captures

```sh
tools/heavy.sh tools/test.sh
tools/capture.sh artdir --res=1920x1080           # desktop, exported release, exclusive lock
tools/capture.sh lookgate                          # canonical shots, snap on and off, after a warm-up pass
tools/capture.sh daynight                          # brightness order, night not black, torch lifts night
# web: export, serve, run the browser check with the same scenario (see deploy-builds)
```

## 6. Verify numerically

```sh
python3 <skills>/matte-look/scripts/still_diff.py build/baseline/artdir build/capture/artdir --roi 50,850,450,1050
# per file: mean signed, mean abs, p95, max, PSNR, pixels changed > 8/255; a summary line
python3 <skills>/matte-look/scripts/still_diff.py a.png b.png --max-mean 0.002     # "no visible change" gate
```

For costs, interleave A/B blocks at a fixed camera (on, off, off, on, on, off;
100 frames each after 32 settle frames, uncapped, exclusive lock) and quote
the delta of block medians. A single run proves nothing; record the machine
load.

For lamps: paired off and on stills plus a third with vegetation hidden;
timing windows by duration; absolute caps; zero late WebGL links (the probe is
in [deploy-builds](../deploy-builds/templates/webgl-link-probe.js)).

## 7. Look

Every still at full resolution and 2x crops, both renderers. In Long Thaw
every one of these passed all numbers and was caught only by eye: inverted
bench legs, glowing midnight clouds, white grass stems, a floating tuft on a
crest, dark octagons under the grass, thatch lifted off thaw edges.

## 8. Review, then show the owner

Cross-model review with independent captures and seeded faults. Then a short
release-client film at fixed fps and a before/after page with matched views
and costs. Encode page videos twice: VP9 WebM first, H.264 `yuv420p` MP4
second, so every browser plays one.
