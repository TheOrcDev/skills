# Clip gate thresholds

A starting set, from Long Thaw's clip lint. Each number has its reason; when
you change one, write the new reason beside it in the same commit. Bands are
upper and lower limits, not floors: a hand-keyed run with twice a real
runner's arm swing passed every floor.

## Body and contact

| Gate | Threshold | Why |
|---|---|---|
| Hand or forearm skin buried | at most 3% on any frame | arms inside a coat read as broken |
| Arm core depth (bone line at 0.6 of skin radius) | at most 4.5 cm inside | a vertex share passed a forearm 21 cm into a thigh |
| Tool through body | at most 1.0 cm, from the tool's own surface | hafts through hoods and thighs |
| Planted foot slide (in game) | at most 3 cm, with at least 20 planted pairs | a floating foot passed with zero pairs |
| Stair penetration | 0 samples over 3 cm, more than 40 samples | ramp colliders cut through visible treads |
| Bone from rest | none within 0.15 degrees of 180, none passing through it | the engine cannot blend it: the spade whipped 473 degrees |
| One-frame turn | 30 degrees or more is a pop; 18 to 20 can be one solver grid cell | |
| Exit step | at most 20 degrees a frame | a zero fade snapped an arm 30 to 99 degrees |

## Gaits

| Gate | Walk | Run | Sprint |
|---|---|---|---|
| Trunk lean forward | 3 to 8 degrees | 8 to 13 | 13 to 20; never behind rest on any frame |
| Pelvis drop | 3.5 to 9 degrees | | |
| Shoulder counter-yaw | at least 4 degrees | at least 8 | at least 10; within 0.12 of a cycle against the hips |
| Arm swing at the shoulder | | 36 to 62 degrees | |
| Wrist travel | | 0.13 to 0.25 of height | |
| Elbow | bent | mean 58 to 88 degrees inside, working at least 15 | |
| Knee lift | | at most 55 degrees | |
| Foot reach at strike | | at most 0.40 of leg length ahead of the hip | |
| Heel recovery | | at least 0.36 of leg above standing height | |
| Hip yaw | | at most 8.5 degrees | |
| Swing foot clearance | over 1% of height on every non-stance frame | | |
| Slopes | uphill leans 6 to 16 degrees more than level, stride at most 0.85 of the walk | | |
| Playback rate | 0.75 to 1.35x of authored speed | | |

## Fists (a gait baked with a fitted fist)

| Gate | Threshold |
|---|---|
| Finger curl | at least 140 degrees on every frame (not a cycle mean) |
| Thumb | at most 6 cm from the index and middle fingers |
| Wrist | at most 8 degrees off the forearm line |
| Drop | the wrist comes at least 0.21 of height below the shoulder, behind |
| Out | the fist not more than 8 cm outside its elbow |
| Middle | each fist at most 5 cm past the chest's middle on its own side |

A missing reading fails; none defaults to a pass. The gates apply when race
data that must exist says so, not when an optional key happens to be there.

## Grips (any clip with a held tool)

| Gate | Threshold |
|---|---|
| Finger to haft surface | at most 1.0 cm on keys, 1.5 cm between |
| Finger pressed into haft | at most 0.5 cm |
| Finger curl (both joints) | at least 110 degrees |
| Thumb | within 1.0 cm of the haft or the fingers it closes over |
| Wrap | at least 9 of 12 30-degree sectors round the shaft covered by skin |
| Tool turn in a firm fist | at most 3 degrees over a clip and between clips holding the same tool |
| Guide hand (a spade's sliding hand) | at most 12 degrees a frame |
| Wrist bend / twist | at most 75 / 100 degrees |
| Grip socket in the fist centre | within 2 cm |

## Digging (clips with spade meta)

| Gate | Threshold |
|---|---|
| Wrists above the head joint | never |
| Pushing boot to the tread | within 3 cm on every push frame, not through it |
| Hip drop in the push | at least 3% of height |
| Blade into the ground | at least 15 cm |
| Carrying face from lift to turn | within 40 degrees of up |
| Blade turn about its shaft | at most 20 degrees a frame |

## Proportions (on the shipped mesh)

| Reading | `any` body | `real` body |
|---|---|---|
| Raised wrist over skull height | at least 1.03 | at least 1.06 |
| Arm (shoulder joint to wrist) over height | | 0.31 to 0.37 |
| Half shoulder width over arm | | at most 0.55 |
| Hands meet in front of the chest | arm plus half a hand reaches the midline | the arm alone does |
