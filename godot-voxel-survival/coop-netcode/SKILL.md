---
name: coop-netcode
description: 'Builds host-authoritative co-op for a Godot 4.7 voxel survival game over ENet and WebSocket at once: one session node with its own SceneMultiplayer, a HostGuard that refuses NaN, out-of-bounds, out-of-reach, forged-sender and over-rate requests, the host deriving every input it already knows, ops as the unit of world replication with a crash-safe op log, late join by paced XOR chunk deltas with a buffered live tail, interpolation with a defined timebase, and Steam isolated to one dynamically loaded file. Use when adding any RPC or replicated state, when building join, reconnect or crash recovery, when items duplicate or vanish, when a dedicated server disagrees with a listen server, when WebSocket clients stall, or when the user says "multiplayer", "co-op", "netcode", "late join", "RPC", "HostGuard" or "cheat".'
---

# coop-netcode

The host owns the world, the op sequence, every inventory and every record.
A client owns only its own movement, and even that is checked. Every request
is refused unless it is finite, in bounds, in reach, from the peer it claims
to be, under its rate, and possible from state the host already holds.

Read [RULES.md](RULES.md) before writing a handler: almost every rule there
is a defect a cross-model review found in code that "worked". Recipes and the
test layout are in [WORKFLOW.md](WORKFLOW.md). A fresh, standalone guard is
in [templates/host_guard.gd](templates/host_guard.gd).

## The shape

```
client                                   host (listen or dedicated)
  MoveState 20-30 Hz unreliable_ordered -> budget, bounds, solid, vertical mirror -> throttled correction
  rpc_request_<verb>(args)              -> sender -> rate -> finite/bounds/reach -> derive from host state
                                           -> mutate -> persist both sides at once -> broadcast
  rpc_action_result(action, {ok, reason}) <- owner only
  rpc_ops_applied(seq, bytes)             <- all authenticated peers; host logs v<ver>:<op> at broadcast
join: challenge -> request_join(token, protocol, manifest) -> snapshot header -> paced XOR deltas
      -> client SYNCING buffers live ops -> applies the tail once -> READY, digest equal
```

- One `CoopSession` node roots its own `SceneMultiplayer`, so GUT runs a host,
  two clients and a late joiner in one process on the production RPC paths.
- Transports are injected: ENet, WebSocket, both at once (a
  `MultiplayerPeerExtension` that owns its own peer id space), Steam loaded
  at runtime, and `OfflineMultiplayerPeer` for single player and QA.
- `src/net/` and `src/sim/` run in the dedicated-server export with zero
  visual nodes.

## Hard gates for every new RPC or replicated state

1. Handler order: `is_server()`, resolve the sender, rate bucket, finite and
   bounds and reach, derive inputs from host state, mutate, persist both sides
   in one write, broadcast to authenticated live peers only.
2. Join snapshot entry, change broadcast and client mirror exist, and an
   ENet test shows a second client and a late joiner see it.
3. Security cases in GUT: unauthenticated, forged `player_id`, NaN and INF,
   out of reach, over rate, oversized strings.
4. Conservation: no item from nothing, none lost on a full inventory, none
   duplicated by a crash (a SIGKILL proof with a negative control).
5. Anything a client can stand on exists in the dedicated server's physics.
6. Tests compare `world_digest`, not just op counts, and fail on zero samples.

## Do not

- Do not trust a payload `player_id`, tool, race, hunger, position of a prop,
  drop table, node kind or item a client claims to hold.
- Do not compare a float the guard has not checked with `is_finite`: every
  comparison with NaN is false, so NaN passes every `>` check.
- Do not send a join in one RPC, or import it in one frame.
- Do not let a test flag on a server binary touch the live save.
- Do not name Steam classes outside the one transport file.
- Do not ship a web client that hosts on WebSocket without a slow-reader
  disconnect (see rule 27).

The world side of ops, deltas and digests is in
[rust-voxel-world](../rust-voxel-world/SKILL.md); packaging the server is in
[deploy-builds](../deploy-builds/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
