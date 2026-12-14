# coop-netcode rules

Each rule has its reason and the Long Thaw finding that set it. Most findings
were "latent": no RPC called the code yet. They were cheap to fix then and
would have been exploits once live.

## Refusals on the host

1. **Check every number with `is_finite` before any comparison.** In GDScript,
   as in IEEE floats everywhere, every comparison with NaN is false, so
   `distance > REACH` and `radius > MAX` both pass NaN. The first guard let a
   client whose own position was NaN dig 500 m away; a NaN clock turned a
   rate bucket into NaN and it never refused again; NaN metres converted to
   0 mm, so the edit landed at the origin. INF was caught; NaN was not.
2. **World bounds in the same guard, for x, y and z.** The Rust core bounded
   only y and the radius; nothing enforced the play area in x and z.
3. **Identity comes only from the transport's sender id.** A payload
   `player_id` that disagrees is a refusal, counted as `forged_sender`. Three
   follow-ups bit: the first server made `PlayerId = peer_id` on raw connect,
   so the forged-sender test could never fail; a Steam join took the id from a
   self-chosen LAN token; a UDP client could send a token shaped like a Steam
   id and claim that player's save. Map a join token (stored hashed) to a
   stable id, count raw connections as players only after join, derive Steam
   ids from what the host observes, and refuse Steam-shaped tokens on other
   transports.
4. **Rate buckets are per player and per action, and survive reconnects.**
   Dropping them on disconnect meant reconnect refilled them. Shared buckets
   were a defect too: fuelling and carrying throttled each other. Long Thaw:
   dig 4/s, place 2/s, deposit 10/s, move 30/s, combat 6/s; pruned after 60 s
   idle.
5. **The host derives every input it already knows.** Re-harvesting one slot
   paid out every time (3 requests, 12 wood instead of 4). A forage request
   let the client name the node, chunk, slot and position: a slot 7 km away
   harvested fine. Equip created items the player did not own. Craft consumed
   inputs before checking outputs fit. A dig trusted the client's tool (granite
   bare-handed), race (another race's ore bonus) and hunger. Fix: a host
   registry keyed by (chunk, slot) filled from the deterministic scatter,
   `is_harvested` checked before a seq is allocated, equip as a move, craft
   simulated first with a rollback snapshot, and dig handlers that take a
   player id and look up the rest.
6. **Reach includes the brush radius; rotations match the engine.** A radius-8
   dig centred 6 m away removed ground 14 m from the player: check
   `distance + radius`. Protection boxes rotated by `-a` were mirrored, so both
   ends of a building at 30 degrees were unprotected; use
   `Basis(Vector3.UP, rot).inverse() * rel` and test against `to_local()` at a
   non-axis angle. The world's edit band reaches 1 m past the radius: test
   protection there.
7. **Movement is a distance budget, not a per-packet speed check.** `dist <=
   24 * dt + 2.0` per packet at 30 packets a second allowed about 96 m/s; the
   fixed slack per packet is the hole. Refill a per-player metre budget at the
   race's fastest speed plus headroom, cap the reserve at 2 m, and add a host
   mirror for vertical motion. Expect many rounds of "honest player refused"
   against "cheat accepted": the jump mirror grew to about 30 tuned constants,
   each tagged with the finding that set it.
8. **Relayed state is whitelisted and bounded before relay.** An animation
   state dictionary of any nesting was forwarded 30 times a second to every
   peer. Now: at most 8 keys, strings at most 48 characters, no nested
   containers or objects, enums against allow-lists, floats clamped, NaN
   rejects the whole state. Trap: a whitelist strips new fields silently;
   another lane's new view field never arrived and its test passed because it
   fed the field straight into the view. Every new relayed key needs a
   whitelist line and an over-the-wire test.
9. **Cap every RPC string at entry,** before hashing or filtering: names,
   ids, tokens, auth tickets. Oversized join arguments refuse and disconnect.
10. **Pre-auth hygiene.** Refuse banned IPs before they hold a slot, cap
    unauthenticated peers per IP, evict after 10 s without a join, send a
    random nonce, answer a password as `sha256(nonce:sha256(password))`
    compared in constant time, lock an IP out for 30 s after 3 bad tries,
    limit joins per IP per window, and refuse a missing or different protocol
    string (game build + net protocol + generator version + edit-op version)
    with a readable message. Mixed builds otherwise carve different rock.
11. **Behind a reverse proxy, an unknown client IP fails safe, not open.**
    The first fix returned an empty IP behind an untrusted proxy so the
    proxy's own address was never banned; that silently disabled IP bans, the
    per-IP cap, the join limit and the password lockout (the lockout key
    became the peer id, so a guesser just reconnects). Put unresolved peers in
    one shared bucket, warn at boot when WebSocket is on with no trusted
    proxies, strip `:port`, and trust only the proxy's own network, not all
    private ranges.
12. **The public health endpoint leaks nothing.** It served the world seed,
    which lets anyone pre-generate the map and its resources. Full details to
    loopback callers only.

## Persistence and crash safety

13. **Persist ops at broadcast; on boot, replay the whole log before handing
    out any seq.** Ops went to a log row at once, but chunks and the world's
    op seq saved only at autosave. After a crash the host loaded the older
    world, never replayed the log, and reused seqs already in it; every late
    joiner then hit a seq conflict and got an empty world. Replay (idempotent
    per chunk), then set every allocator past the larger of the world's seq and
    the log's.
14. **Tag every logged op with its edit-op version** and refuse to host a log
    this build cannot replay.
15. **Compact the op log only inside the transaction that saves the chunks
    and the seq,** with one ranged delete, so rows logged during a background
    save survive.
16. **Write both sides of an item move at once.** A deposit into a hearth was
    saved at once, the inventory only at autosave; a crash gave the items back
    and kept them in the hearth, repeatable at will. The first SIGKILL proof
    passed even without the fix, because the bot disconnected (and the host
    saved its inventory) before the kill. The redone proof kills the server
    with the bot connected inside the autosave window, and includes a negative
    control with the fix stubbed out that must fail.
17. **Test flags never touch the live save.** A parity flag re-seeded the open
    world and saved on exit, corrupting the next boot. Gate flags need an
    explicit non-default database or run in memory, and exit without saving.
18. **Test-only hooks compile out of release.** A saver test rendezvous shipped
    in release and made a transaction take 2 s. `cfg(test)` is not enough when
    another crate's tests compile this crate as a dependency: use a non-default
    feature enabled only from `[dev-dependencies]`, and check the release
    library's symbols.
19. **A latency test needs a contended sample.** The saver test passed with
    three uncontended writes, zero retries and 0.0 ms worst wait. Require at
    least one retried write, and keep a probe that injects a delay and must
    fail.

## Late join

20. **Joiners generate the base from the seed and fetch only edited chunks,
    XORed against the base and zstd-compressed:** about 150 bytes per chunk
    instead of 13 to 21 KB.
21. **Decode network data with hard caps:** compressed input cap, exact
    decompressed length, known format byte, coordinate and seq range checks.
    A tiny crafted payload otherwise exhausts a client's memory.
22. **The joiner stays SYNCING, buffers live ops, imports every delta, then
    applies the buffered tail once.** The world skips ops at or below each
    chunk's seq, so an op already inside a delta is harmless. The first test
    really raced: a 150 ms snapshot delay with 5 live digs, asserting buffered
    ops > 0 and equal hashes.
23. **Pace the join on both sides.** 166 edited chunks exported in one handler
    stalled the host 175 ms and the client 176 ms; every player feels a host
    stall, and it crosses 50 ms at about 45 chunks. Send a header first, stream
    batches under a per-tick budget shared by all joins (Long Thaw: 4 chunks or
    8 ms; 2 on the single-threaded web build), cache exported bytes by seq.
    After: 403 ms over 25 ticks, worst host tick 8.6 ms, 82 live ops landed
    mid-stream, digests equal. Keep reliable ENet batches under 256 KiB: ENet
    fails silently above its packet limit.
24. **A held op holds every chunk it touches.** With a proximity join radius,
    an op straddling a deferred and a near chunk was held whole, later ops
    raised the near chunk's seq, and the held op was then skipped there for
    good. Op counts matched 3 of 3 while the digests differed: assert the
    digest.
25. **The join snapshot carries every replicated record type, and the server
    checks its size.** Hearths were missing from the snapshot; vitals reached
    non-host players only when they ate, so their hunger never drained; a
    snapshot over the client's cap was dropped silently and the join hung at
    SYNCING. Refuse oversize on the server with a reason.

## Transports

26. **Raise WebSocket buffers before bind or connect.** Godot's default
    64 KiB buffer is smaller than one join batch, so join failed at once. Long
    Thaw: 1 MiB buffers, 4,096 queued packets, a 30 s heartbeat (proxies kill
    silent sockets), 48 KiB parts reassembled with bounds checks and a total
    cap.
27. **A slow WebSocket reader must be disconnected, never silently starved.
    (Open in Long Thaw.)** 400 reliable 48 KiB packets to a peer that stopped
    reading: every `put_packet` returned OK, the engine logged out-of-memory
    320 times, the client got 80 of 400 after resuming, and stayed
    "connected". ENet delivers or times out; WebSocket through Godot does
    neither. Browsers pause background tabs, so this is the normal web case.
    Measure the whole queue (engine plus any relay buffer), disconnect with
    "too slow, rejoin" over a cap, and write the test so it passes only on
    "disconnected" or "nothing lost".
28. **WebSocket is TCP: `unreliable_ordered` still blocks behind
    retransmits.** Fine for 1 to 8 players with a 120 ms interpolation buffer;
    write it down. WebRTC was rejected: it needs signalling, STUN, TURN and an
    extension on the server.
29. **Steam lives in one file loaded at runtime, and five layers keep it out
    of the server.** Only that file names Steam classes (`load()` behind
    `ClassDB.class_exists` and not `dedicated_server`); a lint fails on Steam
    names elsewhere; the server preset excludes the addon; the export scans
    the `.pck` bytes and the export directory; a server that finds the class
    at boot exits with an error. Steamworks trap: friends-only lobbies never
    appear in a lobby list query; discover them through friends' game info.
30. **Treat a peer as live only if its transport says so** before broadcasting
    or disconnecting, and delay a kick 0.15 s so the refusal message flushes.
31. **Throttle reliable corrections:** one per player per 0.15 s. A hostile
    client could otherwise trigger 30 a second on the reliable channel shared
    with inventories.
32. **Interpolation needs a defined timebase.** Snapshots were pushed on one
    machine's boot clock and sampled on another's; tests passed because they
    used one clock. Keep `offset = min(local_receive - remote_send)` per peer
    with slow drift, clamp extrapolation (a velocity of 1e6 drew a player 150
    km away), blend out of extrapolation over 100 ms, and test with clocks
    tens of seconds apart.

## Dedicated server

33. **Anything a client stands on exists on the dedicated server.** Clients
    mounted building colliders from art files the server export excludes; an
    honest player on a dedicated server stuck at +0.24 m on a stair with 9 to
    14 corrections, while listen-server tests (host and client in one physics
    space) passed. Bake collision shapes to data outside the art folder, load
    them on both sides, and test with a client whose physics world cannot see
    the host's (a SubViewport with its own `World3D`). After: +2.96 m climbed,
    0 corrections.
34. **SIGTERM: a native flag polled every tick, save, checkpoint, exit 0, and
    the server runs as PID 1 via `exec`.** A SIGTERM before the handler is
    installed is ignored by PID 1 (use an init process or install it first);
    a final-save wait equal to the stop grace gets SIGKILLed (make the grace
    longer); exit non-zero when the save failed.
35. **Pause the sim when nobody is connected.** Hunger, weather, fuel and
    spoilage freeze; autosave runs only if dirty.
36. **Never let two server processes open one save.** A rolling update starts
    the new container while the old one writes its final save; SQLite stops
    corruption, not lost work. Recreate instead, or take a lock file at boot.
37. **Autosave on a saver thread.** About 0.2 ms on the main thread against 29
    to 70 ms inline for a 256-chunk compacting save.

## Tests that tell the truth

38. **Assert the client's view, not just the host's state,** and the world
    digest after every join.
39. **Hand-clocked tests step every session.** A test that stepped two of five
    sessions produced phantom refusals.
40. **Resend unreliable packets until a host receive counter moves.** One lost
    packet under 12-way parallel load failed 1 run in 60.
41. **Seed faults and keep negative controls.** The web review seeded four
    faults: two had to be caught, two had to pass. A crash proof without a
    negative control proved nothing (rule 16).
