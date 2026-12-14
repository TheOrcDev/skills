# What kept going wrong

Sixteen defect classes from over 230 cross-model reviews of Long Thaw, ranked by
how many review files hit them (approximate). Use it as a checklist: for each
class, ask the question and try the probe.

| # | Class | Files | Ask | Probe |
|---|---|---|---|---|
| 1 | **Gate passes vacuously or fails open** | ~45 | What happens when it measures nothing? | Feed it zero samples, an empty list, a missing key. Grep for `worst = 0`, `if x.get(`, substring `PASS` matches, exit 0 after a failed judge. |
| 2 | **Gate covers part of the problem** | ~35 | Which phases, siblings, headings, slopes, vertex subsets does it skip? | List the full set (all races, species, actions) and diff it with what the gate iterates. Look for hard-coded IDs and early returns after a phase. |
| 3 | **Metric measures a proxy** | ~25 | Is this the drawn, skinned, posed thing, in absolute units? | Compare rest pose vs frame 0, unskinned vs skinned, unsigned vs signed distance, cached vs live value, ratio vs absolute ms. Check the check script applies the same fix the runtime does. |
| 4 | **Seeded faults pass** | ~15 | Did anyone watch this gate fail? | Seed a fault just past the threshold. |
| 5 | **Only visible in an exported capture or film** | ~40 | Did anyone look at the release build's frames? | Re-capture; step through frames; several angles. |
| 6 | **Frame-rate, timing and order dependence** | ~25 | Does it pass at 30, 60 and 144 fps, alone and in the suite? | Run at fixed 30 and 60; run the test alone; look for wall clock instead of sim time, `physics_frame` vs `process_frame`, float boundaries (9/30 is not 0.3), one-frame events aliasing at low fps. |
| 7 | **Fix satisfies the gate, breaks the intent** | ~20 | Does the fix make the thing right, or the number right? | Look at it. Wing panels floated off the body to keep an overlap check at 0; a lint "fix" started 16,857 empty raycasts. |
| 8 | **Fixed one instance, siblings broken** | ~15 | Where else was this pattern copied? | Grep for the pattern; run every race and species. An Orc-only fix; a fix gated on a hand-picked list of two species. |
| 9 | **Client/host divergence, trusting the client** | ~20 | Could a client send this value? Would a dedicated server see the same world? | NaN, forged ids, client-supplied tool or race, re-harvest, version handshakes missing a version. |
| 10 | **Leaks, missing teardown, unbounded growth** | ~20 | What frees this, on every exit path? | Run long; count map sizes; check RIDs at exit; disconnect and reconnect. |
| 11 | **NaN, INF and bounds** | ~20 | What does NaN do here? | Every float input through `is_finite` first. |
| 12 | **Unmeasured main-thread stalls** | ~20 | What does this cost on the frame it happens? | Per-frame probe CSV; first-use of every kit, shader, scene. A grass rebuild at 25.8 ms, a name filter at 20.3 ms, an SQLite lock held through compression. |
| 13 | **Shared infrastructure collisions** | ~15 | What if two lanes run this at once? | `/tmp` paths, ports, locks, board conflict markers, LFS pointers, `rm -rf` on a parent path, reviewers overwriting the author's stills. |
| 14 | **One-frame snaps at hand-offs** | ~10 | What happens on the frame state changes? | Plot the joint path across the transition: a 760 mm wrist teleport, a -0.47 m pop, an idle flash. |
| 15 | **Docs and contracts drift from code** | ~15 | Does the code do what the commit, the contract and the docstring say? | Count the tests; open the artifact the summary names; read the CONTRACT against the code. |
| 16 | **Constants tuned for one body or domain** | ~10 | Was this number measured on this body? | Orc-calibrated clearances on a Dwarf; humanoid gates pasted into an animal plan; metre thresholds that should scale with height. |

## Building-specific repeats

- Gates blind to the exact pieces in the scene (hard-coded piece IDs skipped
  the two beams that clipped).
- Assumed dimensions instead of measured bounds (a lashing scaled by guessed
  sizes protruded 20 cm).
- Transparency used as a construction effect (screen-door fades made walls
  see-through).
- Effects that never resolve (chips vanishing mid-air, pegs popping across
  LODs, a mallet floating off the hip).
- Stills taken before the reveal settled.

## Network-specific repeats

- NaN through every bounds check; client-supplied values the host knew.
- Items created or lost (re-harvest, equip, craft into a full inventory,
  crash between two writes).
- State never replicated to late joiners.
- Tests that passed for the wrong reason (one shared clock, a player placed
  exactly on the seat, op counts equal while digests differed).
