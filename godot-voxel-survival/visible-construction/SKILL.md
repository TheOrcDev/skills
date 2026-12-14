---
name: visible-construction
description: Adds prefab building with visible construction to a co-op voxel survival game. One size standard every body fits (doors, stairs, headroom, use points) checked by lint and by walking real collider stand-ins through every door; buildings as stages chained on typed sockets; placement validated the same way on host and client, flattened by a deterministic versioned terrain op and protected by a rotated box that matches it exactly; fixed-point credit with refunds from what was actually deposited; one collider source for server and client; and pieces that appear only when funded, in support order, solid and settled, with an off-engine dry fit, render budgets on the shipped bytes and a hand-off to a builder animation. Use when designing the building system, adding a building or a kit, placing, funding, deconstructing or protecting buildings, animating construction, or when the user says "building", "construction", "prefab", "kit", "stage", "socket", "door size" or "longhouse".
---

# visible-construction

Players place whole pre-made buildings on voxel terrain. Big ones go up in
stages (foundation, floor, upper floor, roof) joined by snap sockets, funded
by deposits from any player, and the player watches each funded piece lower
into place. The building system touches every other system: terrain edits,
the host's authority, saves, colliders on a headless server, animation and
the render budget.

Read [RULES.md](RULES.md) first. The order to build it in is in
[WORKFLOW.md](WORKFLOW.md). Data shapes are in
[references/data.md](references/data.md). Bundled:
[scripts/size_standard_lint.py](scripts/size_standard_lint.py) (with tests)
and [templates/protection_volumes.gd](templates/protection_volumes.gd)
(with a headless test).

## The shape

```
content/buildings/<id>.json   stages: part or options, "on": parent.socket, cost, perk-eligible flag
content/parts/<id>.json       plug type, typed sockets, doors, stairs, keep zones, slots, colliders (box/convex)
sim/  (headless-safe)         validate_placement -> Flatten op (seq'd, logged) -> protection box -> site record
                              deposits -> fixed-point credit -> labour -> stage complete -> refunds from actuals
client/                       site view: credit -> funded pieces -> lower solid, settle -> worker hand-off (ticket)
tools/buildings/              authoring script -> parts JSON + .glb; content lint; dry fit; budgets on final bytes
```

One function resolves stage transforms through the socket chain, and the
host colliders, the client visuals and the LOD batches all use it.

## Hard gates

1. **Size standard:** the lint passes, and the catalogue-fit scenario walks
   every collider band through every door and up every stair in the exported
   client.
2. **Placement parity:** host and client run the same validation; the host
   re-validates; a protected dig is refused; a seam dig across a chunk corner
   works; cold reload hashes are identical.
3. **Conservation:** no materials from building and deconstructing; a crash
   between a deposit and a save duplicates nothing.
4. **Dedicated server:** a player climbs the stair on the exported server
   with zero position corrections.
5. **Visible construction:** pieces are fully opaque while they move, never
   pass through earlier pieces at any LOD, settle before stills, and every
   transient effect lands and retires.
6. **Budgets on the shipped bytes:** triangles and draws per building per
   LOD, read from the final model files.

## Do not

- Do not change a socket after release; a changed socket is a new id.
- Do not refund catalogue cost; refund what was deposited.
- Do not load building colliders from art files on clients only.
- Do not fade, dither or alpha-blend a solid piece into view.
- Do not instantiate a building scene on a gameplay frame; share one warmed kit.
- Do not measure assumed dimensions; read the mesh's real bounds.

Terrain flatten and protection use the op rules in
[rust-voxel-world](../rust-voxel-world/RULES.md); requests use the guard in
[coop-netcode](../coop-netcode/SKILL.md); the builder's grips follow
[held-gear](../held-gear/SKILL.md). Back to [the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
