# coop-netcode workflow

## 1. Session skeleton

```gdscript
# coop_session.gd (sketch)
var mp := SceneMultiplayer.new()

func _ready() -> void:
    get_tree().set_multiplayer(mp, get_path())   # own RPC space: host + clients in one test process

func start_host_with_peer(peer: MultiplayerPeer, kind: String) -> void:
    mp.multiplayer_peer = peer
    mp.peer_connected.connect(_on_peer_connected)
    mp.peer_disconnected.connect(_on_peer_disconnected)
```

Constructors live in a small transport helper: `create_udp_server(port)`,
`create_ws_server(port)`, `create_dual_server(udp_port, ws_port)`, Steam by
`load()` only when the class exists and this is not a dedicated server, and
`OfflineMultiplayerPeer` for single player and QA (so QA scenarios never bind
real ports that collide with parallel runs).

WebSocket peers: set `inbound_buffer_size` and `outbound_buffer_size` (1 MiB)
and `max_queued_packets` before `create_server` or `create_client`.

## 2. A new action, end to end

1. **Handler** in the session, using the guard from
   [templates/host_guard.gd](templates/host_guard.gd):

   ```gdscript
   @rpc("any_peer", "reliable")
   func rpc_request_dig(target: Vector3, req: int) -> void:
       if not mp.is_server(): return
       var pid := guard.resolve_sender(mp.get_remote_sender_id())
       if pid == 0: return                                   # not joined
       if not guard.consume_rate(pid, "dig", _now()): return _refuse(pid, "dig", "rate", req)
       var p := _players[pid]
       var r := guard.check_dig(p.position, target, DIG_RADIUS)
       if r != "": return _refuse(pid, "dig", r, req)
       var tool := _inventory[pid].held_tool()               # host state, never the request
       var op := OpCodec.dig(_next_seq(), target, DIG_RADIUS, tool.mask)
       _apply_log_broadcast(op)                              # apply, log v<ver>:<op>, rpc_ops_applied to live peers
       _result(pid, "dig", {"ok": true, "req": req})
   ```

2. **Replication:** join snapshot entry, change broadcast, client mirror.
3. **GUT over real localhost ENet** in one process: host, client A, client B
   joining late. Assert:
   - client A's and B's view of the result (not just host state);
   - `world_digest` equal on all three after the late join;
   - refusal counters for: unjoined sender, forged `player_id`, NaN target,
     INF radius, out of reach, over rate, oversize string.
4. **Ports:** take them from the test run's isolated port block (the setup
   skill's `test.sh` exports `TEST_PORT_BASE`), never a fixed number.
5. `tools/test.sh`, then the other-model review with probe scripts kept out
   of the tree.
6. If the server can see it: the exported-server proofs in section 4.

## 3. Late join

Host side:

```
on join accepted:
  header = {players, records, base_op_seq, edited_coords (nearest first), protocol}
  send header (split into <= 48 KiB parts on WebSocket)
  stream = JoinStream(pid, coords)
every tick:
  budget_us shared across all streams; per stream send <= 4 chunk deltas (cached by chunk seq)
  stop when the shared budget is spent; skip peers whose WS queue is over its cap
```

Client side:

```
state SYNCING: buffer every rpc_ops_applied
import <= 4 deltas per tick (2 on web); then apply the buffered ops in one batch
state READY; print world_digest for the test
```

Join test: delay the snapshot 150 ms while 5 live digs land, then assert
buffered ops > 0 and digests equal. Second test: an op straddling a near and
a deferred chunk.

## 4. Proofs on the exported server

1. Export the server preset (see [deploy-builds](../deploy-builds/WORKFLOW.md)).
2. Boot: `<server> --headless -- --world-db=<tmp>.db --seed=<n> --port=<udp> --ws-port=<ws>`.
   Expect `SERVER_BOOT`, `SERVER_NET listening`, 0 `ERROR` lines.
3. **Ops gate:** `--gate-ops=10` applies 10 digs, saves, reloads, compares a
   chunk hash, applies one unsaved op, waits; `kill -TERM` must print
   `SERVER_SAVE` and exit 0; a cold restart shows the 11th op.
4. **Headless bot:** a script that `extends SceneTree`, joins, digs,
   deposits, writes a JSON summary and exits with a distinct code per failure
   (missing starter item, refused, timeout). Modes:
   - plain;
   - listen-compare: the same ops on a listen host must give the same chunk
     and record hashes;
   - crash: `kill -9` the server with the bot still connected inside the
     autosave window, cold restart on the same database, a new joiner's
     digest matches and the next op is `last + 1`; conservation holds. Run it
     once with the fix stubbed out: it must fail.
5. **Dedicated-like physics:** a real client against the exported server
   walks, sprints and climbs a stair; count position corrections (target 0).

## 5. Server config

Precedence: JSON file, then environment, then CLI. Every value clamped or
finite-checked. Typical keys: name, bind address, UDP port (0 disables), WS
port (0 disables), max players (1 to 8), seed, data dir, autosave seconds
(at least 10), password (hashed at load, never on the command line in
production), trusted proxies, starter kit (off on public servers: a wiped
browser token would farm kits), join radius.

## 6. Review checklist for a netcode diff

- [ ] Every float argument goes through `is_finite` before a comparison.
- [ ] Sender resolved from the transport; payload ids only compared.
- [ ] No input the host already knows is read from the request.
- [ ] Item moves write both sides in one batch; a crash test with a negative control.
- [ ] Join snapshot, broadcast and mirror for new state; late joiner test.
- [ ] Rate bucket per action, kept across reconnects.
- [ ] Strings capped at entry; relayed dictionaries whitelisted.
- [ ] Digest asserted, sample counts > 0, every session stepped.
- [ ] Nothing a client stands on is client-only data.

## 7. Testing the HostGuard template

The test loads `../templates/host_guard.gd`, so copy this skill's
`templates/` and `tests/` folders side by side into a Godot 4.7 project (a
throwaway one is fine) and run it there; no addon is needed:

```sh
mkdir -p /tmp/guard-test && cd /tmp/guard-test
printf 'config_version=5\n[application]\nconfig/name="guard-test"\n' > project.godot
cp -r <skills>/coop-netcode/templates <skills>/coop-netcode/tests .
godot --headless --path . --import
godot --headless --path . -s res://tests/test_host_guard.gd        # HOSTGUARD PASS, exit 0
```

In your game, keep the test beside the guard and add it to `tools/test.sh`.
Seed a fault once to watch it fail: delete the `is_finite` check in
`check_dig` and the NaN-radius case fails.
