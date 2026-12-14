# Gaits, the foot sampler and the paid queue

## Gait table (four legs)

Touchdown offsets per foot as a fraction of the cycle, for a right lead, in
the order left fore, right fore, left hind, right hind (pick an order and
keep it everywhere). Duty factor is the fraction of the cycle a foot is on
the ground. A left lead swaps feet by index XOR 2.

| Gait | Touchdown offsets | Duty |
|---|---|---|
| Walk | 0, 0.25, 0.5, 0.75 | 0.58 |
| Trot | 0, 0.5, 0.5, 0 | 0.42 |
| Canter | 0, 0.30, 0.30, 0.60 | 0.35 |
| Gallop | 0, 0.46, 0.26, 0.643 | 0.28 |

Validate a table against footage of the real animal before using it: a
gallop evaluated from one global phase moved both legs of a pair together for
89% of the cycle and the animal read as three-legged.

## Swing path

The swing foot has zero world velocity at both ends of the swing, and lifts
with `sin^2`:

```python
from math import sin, tau

def foot_behind(t: float, duty: float, speed: float, period: float) -> float:
    """Root-local foot offset BEHIND its rest point (metres), t in [0, 1) since touchdown.
    In stance it slides back at exactly the body's speed (planted in the world);
    in swing it comes forward with zero world velocity at lift-off and touchdown."""
    stance = t < duty
    u = 0.0 if stance else (t - duty) / (1.0 - duty)
    return speed * period * (t - duty / 2.0 - (u - sin(tau * u) / tau))

def foot_lift(t: float, duty: float, height: float) -> float:
    if t < duty:
        return 0.0
    u = (t - duty) / (1.0 - duty)
    return height * sin(u * tau / 2.0) ** 2
```

The sampler returns root-local foot targets `(x, y, z, stance)` per foot from
`(profile, gait, phase, speed, period, ground)`; a profile holds the fitted
sole centres. A `contacts()` call returns strike and lift phases for the
gameplay layer (footstep sounds, prints).

## Reference spec (example: a wolf gallop at flee speed)

| Measure | Threshold |
|---|---|
| Stride length over body height | at least 2.55 |
| Duty factor | 0.15 to 0.26 |
| Flights | two per cycle, each at least 2 frames at 60 Hz |
| Elbow, extended | at least 145 degrees |
| Elbow, gathered | at most 85 degrees |
| Trunk pitch | at least 10 degrees peak to peak |

Write one per species and gait from public-domain motion studies before the
redo, and grade joint angles inside their phase windows.

## Paid queue manifest (shape)

```json
{
  "lane": "creatures", "status": "READY",
  "cap_credits": 250, "stop_spent": 8000, "balance_floor": 1500, "automatic_retries": 0,
  "jobs": [
    {"name": "<species>", "status": "READY", "source": "<concept dir>",
     "sha256_views": {"front": "<sha256>", "left": "<sha256>", "back": "<sha256>"},
     "endpoint": "multiview-to-model", "takes": 1, "quote_credits": 50, "options": {}}
  ]
}
```

The runner writes results and the ledger; everyone else only reads. The cap,
the spend stop and the floor are three independent stops: any one halts the
queue. (Numbers here are placeholders; set your own.)

## Attack tell timing (example values)

| Attack | Wind-up (s) | Active (s) |
|---|---|---|
| Pinch | 0.42 | 0.14 |
| Lunge | 0.38 | 0.16 |
| Gore | 0.50 | 0.18 |
| Head sweep | 0.56 | 0.20 |
| Spring | 0.40 | 0.16 |

Warnings 1 to 4 s, stagger 1.5 s, dodge window 0.4 s, block window 0.85 s.
