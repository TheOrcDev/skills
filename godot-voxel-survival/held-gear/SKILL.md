---
name: held-gear
description: Puts visible gear on humanoid characters in a Godot 4.7 game and makes it read as held, worn and carried. A pure gear selector shared by host and clients, sockets and oriented grip markers on every item, hand IK that goes to the item and never the other way round, power grips measured on skin against the haft with one seat per fist, grip sockets that are never cross-faded, loads fitted against the posed body, rescue carry with squash shapes, and Rule 41 - carried gear shows bounded, gait-driven lag and swing relative to the chest, never riding rigidly, never passing into the body - with a fixed-step spring template and its test. Use when adding tools, weapons, packs, logs or any carried item, fixing hands that miss a handle or a tool that turns in the fist, tuning sway, or when the user says "gear", "socket", "grip", "held tool", "axe", "spade", "carry", "pack", "it rides like a rail" or "Rule 41".
---

# held-gear

An item is a rigid mesh on one socket. The hands reach for grip markers on
the item. Which item sits on which socket is a pure function the host and
every client compute the same way. Everything that moves the item on top of
the clip (lag, sway, wrist swing) is client-only, cosmetic, fixed-step and
bounded by measurements against the posed body.

Read [RULES.md](RULES.md) first; the build order is in
[WORKFLOW.md](WORKFLOW.md). Bundled:
[templates/trail_spring.gd](templates/trail_spring.gd) (the fixed-step
damped spring behind Rule 41, with a headless test).

## The shape

```
GearSelector (pure; host + clients): inventory, content, held item, race, previous view -> GearView
GearPresenter (client): mounts rigid meshes on socket markers; fits loads against the posed body
item markers: GRIP_R, GRIP_L, GRIP_TRAIL, GRIP_SHOULDER, HANG, NOCK  (origin mid-fist, +Y along the handle, +Z to the wrist)
runtime: action clip -> grip hold (socket rotation unblended) -> trail offset (Rule 41) -> hand IK -> arm IK -> wrist align
```

## Rule 41, in one paragraph

A tool trailed in the hand (and other settled two-handed carries) must show
bounded, gait-driven lag and swing relative to the chest while the
character moves; nothing may ride the body rigidly "like a rail", and the
motion is limited so it never touches the skin. A diagnostic on the Orc
found 19 of 36 tool and gait cases rigid (the spade moved 0.004 mm). A spring
driven by a chest marker's linear and angular acceleration, with limits
measured per tool against the posed skin, took it to 0 rigid of 36 on the
Orc, 0 of 108 on the other three races at 60 fps, and all 219 live cases
clear of the skin across four races at 30, 60 and 144 fps.

## Hard gates

1. **Grips:** every finger within 1 cm of the haft, curled at least 110
   degrees, the thumb closed, 9 of 12 sectors wrapped, the tool turning at
   most 3 degrees in a firm fist over and between clips.
2. **Mounting:** the hands within 1.5 cm of their grips in motion from three
   views; the grip socket within 2 cm of the fist centre.
3. **No penetration:** hand and forearm burial at most 3%, no tool or load
   inside the body, worn gear not more than 2 cm inside a body capsule.
4. **Rule 41:** no rigid case (travel under 1 mm and turn under 0.1 degrees)
   for any tool and gait on any race, every case clear of the skin, at 30, 60
   and 144 fps.
5. **No pops:** no fade or weight zeroed in one frame; the haft turns less
   than 1 degree a frame through stance, walk, run and back.

## Do not

- Do not move the hand to the item's pose in the clip and the item to the hand at runtime.
- Do not place grips by bounding box and call it done.
- Do not cross-fade a grip socket between a base clip and an action clip.
- Do not hard-code a haft radius; read it from the asset at its scale.
- Do not drive a spring from the hand it then moves (IK feedback).
- Do not put any of this on the network.

The body, clips and runtime order are in [race-rigs](../race-rigs/SKILL.md).
Builders carrying timber are in
[visible-construction](../visible-construction/RULES.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
