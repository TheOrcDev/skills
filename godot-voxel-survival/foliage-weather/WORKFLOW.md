# foliage-weather workflow

## 1. Plan the views and budgets

Matched views (same seed, time, weather, wind phase, cameras): meadow at eye
and knee height and looking down, a forest edge, a hillside, a village, a
lamp pool at night, a cave mouth, a mid-thaw slope. Budgets per feature in
ms and per weather state in percent of a clear control.

## 2. Globals first

Declare the globals in [references/globals.md](references/globals.md), make
the wind module the only writer of its values, add the one-writer lint, and
feed the wind clock from the synced world clock before any plant exists.

## 3. Grass

1. Cells (8 x 8 m) built from one batched native ground query each, only
   cells overlapping an edit dirtied, built inside a per-frame budget.
2. Blades and flowers as multimeshes per cell; a fade that scales all axes;
   vertex early-outs for faded blades; flowers merged into one draw per cell.
3. Roots snapped per tuft and sunk; snow handled by the shared root sink.
4. Tests: cell budget on cell-finish frames with an injected-stall mutation;
   every root at or below ground; crest snap within 0.3 m.
5. Shader variant sweep in one run for render-mode savings.

## 4. Trees and shrubs

1. Source meshes (generated or bought) through the cleanup pipeline: weld,
   largest component, metres and root pivot, repair, decimate per LOD,
   reject bad LODs, bake wind weights and phases, strip baked snow and
   highlights.
2. Batches per cell x species x LOD with shared bounds; near-only trunk
   colliders; neighbourhood crown scaling.
3. LOD band probe walking both ways across each boundary; a checker with
   seeded faults (re-hidden far batches, stretched near band, colliders on
   far LODs) that must fail.

## 5. Weather and snow

1. Host weather sim and replication (snapshot, front change, save, 20 s
   refresh); clients blend on a new sequence only.
2. Surface-load rules per state, explicit, with a test over every state the
   picker can roll.
3. Snow field and retention in one include with a GDScript mirror for tests.
4. Shelter mask: recentre by a prebuilt ring order, carry dirty columns
   across recentres, always on (slow sweep when dry).
5. Precipitation multimesh with shelter in the vertex shader; zero draws when
   dry.
6. Weather audio loops checked at the seam.

## 6. Gates

```sh
tools/heavy.sh tools/shader_check.sh            # every foliage and weather shader, both renderers
tools/heavy.sh tools/test.sh
tools/gpu_lock.sh --exclusive -- tools/weather_capture.sh build/weather/candidate    # 5 views x 5 states, desktop
# and the web build in a real-GPU Chromium (see deploy-builds)
python3 tools/weather_check.py build/weather/base.log build/weather/candidate.log    # median of paired ratios per state
tools/capture.sh artdir --res=1920x1080         # matched views against the baseline
```

`weather_check.py` reads `DATA <view> <state> <median ms or fps>` lines,
refuses a log without the renderer string and completion marker or with a
shader error or a software rasteriser, takes the median of the five view
ratios per state against clear, and exits non-zero "over budget for
<state>".

## 7. Look, co-op, review

- Every still at full size and 2x, both renderers: floating tufts, white
  stems, octagons, flying thatch, glowing clouds were all caught only by eye.
- Two clients side by side: same sway, same snow; a late joiner converges.
- A client digs into a snowy bank: no snow inside the new hole on the next
  frames.
- Cross-model review; a fixed-fps film for the owner.
