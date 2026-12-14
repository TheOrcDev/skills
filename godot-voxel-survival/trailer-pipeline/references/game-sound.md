# Game sound

The same audio rules, applied to the sounds the game plays.

## Manifest first

One JSON source generates the readable table, the runtime bank and the
validation:

```json
{"id": "sfx_dig-snow_01", "kind": "oneshot", "priority": "high", "route": "sfx-model",
 "status": "todo", "variants": 4, "event": "dig.snow", "bus": "sfx",
 "prompt": "a spade blade pushed into packed snow, one firm crunch, close, dry"}
```

- Status moves `todo -> generated -> picked -> in_game`.
- Ids match `^[a-z]+_[a-z0-9-]+(_[a-z0-9-]+)*$` with category prefixes.
- Voices never route to an open SFX model.
- Every shipped file has a sidecar: route, model, prompt, credits, licence,
  review link, `superseded_by`.

## Generate

- Deterministic seeds, pinned model revision and weights hash.
- Whole seconds on models that need them; trim after.
- Loops: 3 takes at length + 3 s. One-shots: 2 takes per variant.

## Gate A: metrics per take

| Flag | Threshold |
|---|---|
| `too_quiet` | below -50 LUFS |
| `silent_lead` | over 0.3 s |
| `silent_tail` | over 1.5 s |
| `short` | under 0.05 s |
| `clipped` | any |

Plus integrated loudness, true peak and peak recorded per take.

## Gate B: a review page per batch

Each take embedded as a small Opus data URI (a 7.5 MiB page limit), previews
levelled to -23 LUFS without touching the raw files, keep or reject and a
best pick per item.

## Gate C: listening review by the other model

Per take: `file | KEEP / MAYBE / REJECT | reason with numbers`, plus a picks
file. A person hears the finalists only.

## Post

- Slice footsteps into single steps, round-robin across keepers.
- Music: cut on bars, or rebuild drums on an exact grid; `_wrap` previews
  (the last 8 s into the first 8 s) and a `_mix` preview over the chosen stems.
- Loops: the seam jump against the interior p99 of sample-to-sample
  differences (rain: 0.004 against 0.021).
- Ship a master FLAC plus the engine file, the sidecar, status `picked`, the
  bank regenerated.

## Engine targets

- 48 kHz mix rate.
- The whole mix at -23 LUFS plus or minus 2 over ten minutes of play, true
  peak at most -1 dBTP.
- 48 voices with per-category caps.
- Randomiser: pitch plus or minus 5%, volume plus or minus 2 dB, no repeat
  across 3 or more variants.
- Tests: every stream loads; the bus layout matches the manifest.
