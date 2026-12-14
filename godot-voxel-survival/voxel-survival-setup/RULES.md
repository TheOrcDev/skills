# voxel-survival-setup rules

Each rule has its reason and the failure that set it. Some come from the game
before Long Thaw (an earlier game whose lessons were written down
before the first line of Long Thaw), most from Long Thaw itself.

## Proof

1. **Only the exported release client in a real-GPU window counts.** The
   earlier game lost weeks to bugs that lived only in player builds: static
   batching packed an 89,077-vertex ground into a 16-bit index buffer and
   made 562 sliver triangles float 0.5 m up while the editor's before/after
   similarity read 1.000; the broken build even benchmarked faster; stripped
   shader variants hid health bars only in the player build. In Long Thaw: a
   capture with a stale pack showed 9.5 cm of clearance where the real build
   had 5.3 cm; contact checked in Blender passed while Godot's import cut 37
   spline keys to 16 linear ones and added 2.8 mm of float; a capture scene
   that set positions by hand hid a sit pose hovering at 55% of standing hip
   height. The runner records release, headless and software-GPU flags and
   refuses the wrong ones.
2. **Lint pass is not acceptance.** A clip lint printed `pass: True` while a
   forearm sat 21 cm inside a thigh, because the burial gate counted the
   share of buried vertices (0.6%) and not their depth. Every asset goes
   `candidate -> lint-pass -> exported visual review -> owner accepted`.
3. **Every gate fails closed.** The most common serious defect in over 230
   reviews: a scenario failed its judge but exited 0, so the capture printed
   OK; a 100 ms latency gate passed with 0 samples because the worst value
   started at 0.0; a shell check matched `*PASS*` inside "FAIL ... PASS"; a
   lossless-import test inspected 0 files; `if c.get("fist"):` skipped six
   gates on three of four races while the log said PASS. Start worst values
   at INF or -1, exit 2 when nothing was measured, print sample counts, and
   match an exact pass line.
4. **Seed a fault for every gate and watch it fail.** An attack with all 88
   channels flattened to frame 0 passed three gates; a 6 mm float passed 9 of
   9 because the test read unskinned rest-pose vertices; the only negative
   test sat at 150 times the threshold, so a gate loosened to 0.25 m still
   passed. Seeds sit near the threshold, and a new test must fail on the old
   commit.
5. **Gate the whole timeline, every sibling, at 30 and 60 fps.** A gate
   returned early after one phase and left 568 carry frames unchecked; a
   ground gate checked 18 of 20,396 vertices while a claw went 275 mm
   underground; sampling every 6th frame read 12 mm against a real 18.4 mm; a
   test passed only above 420 fps; a loop of 270 frames was shorter than the
   action at 60 fps. Drive loops by simulated time, name the full set of
   races, species, headings and slopes, and run timing checks at fixed 30 and
   60 fps.
6. **Measure what is drawn, not a proxy.** An unsigned palm gap read 1 mm
   (pass) while 44 to 99% of the hand was buried; a cached touch gap read 0 mm
   while the drawn fist was 8 to 18 cm off the handle; a lamp cost judged as
   an on/off ratio read 0.99x after the fix moved 6.25 ms into the "off"
   baseline. Measure posed, skinned geometry with signed distances, and
   absolute milliseconds against a fixed baseline. Godot trap: skeleton
   modifier results are visible only inside `Skeleton3D.skeleton_updated`;
   reading bone poses later in the frame returns the pre-modifier pose.
7. **Keep warm-up, teleports and post-run stills out of in-run numbers.** A
   29 ms streamer maximum came from a teleport after the run (the real one was
   7.4 ms); a median-only budget missed an injected 15 ms stall. Reset samples
   when sampling begins; report p50, p95, p99, max, frames over 1.5x the
   median and over 50 ms.
8. **Frame-time guard: no frame over 50 ms, p99 at most 25 ms, p50 at most
   16.7 ms at the target resolution.** On a small integrated GPU that meant
   720p for proofs; speed claims came from a faster second machine.
9. **Step through your own film frame by frame before anyone else sees it.**
   Three reviewer passes in a row were followed by defects a human found in
   the film; a reviewer found a bow mounted backwards at frame 215 of the
   author's own submission.

## The shared machine

10. **One lock file, three modes, first come first served.** The box draws
    on a 2-CU GPU that shares clocks and memory bandwidth with a 16-core CPU.
    A Blender bake during a capture raised render CPU time from 1 to 15 to 20
    ms and made a fake 59.9 ms "regression". `--exclusive` for proofs and
    real-time films, `--gpu` for fixed-fps Movie Maker footage, `--shared`
    for CPU-heavy jobs. The first version preferred writers, and a chain of
    captures starved imports for 30 minutes; FIFO tickets fixed it.
11. **Lock fds never reach the job's children.** A daemon spawned by a job
    held the lock after the job ended and a capture waited for nothing. A
    SIGKILLed waiter left as a zombie wedged the queue. Non-interactive bash
    ignores Ctrl-C in background jobs. [scripts/gpu_lock.sh](scripts/gpu_lock.sh)
    handles all three, and its tests cover them.
12. **Wrap every CPU-heavy step in `heavy.sh`; never a windowed run.** A
    windowed run inside `heavy.sh` waits for an exclusive hold while its own
    parent holds a shared one: deadlock until the timeout, no stills. The lock
    refuses that nesting with exit 2.
13. **Batch exclusive captures into one hold, after a polite wait.** Three
    back-to-back exclusive sweeps from one lane kept everyone else's bakes off
    the GPU for hours. Wait for about 90 s of quiet, then run several
    captures inside one hold. Shader compile checks need no exclusive hold.
14. **Never take frame times from software rendering or a virtual
    framebuffer.** For unattended Linux captures, start a private headless
    Wayland compositor on the real GPU and run the game through XWayland at
    the exact resolution (the desktop's tiling manager resized windows, and a
    Wayland protocol hung on shutdown). Start it before taking the lock so the
    compositor never inherits it.
15. **Isolate every test run.** Parallel lanes collided on network ports and
    on the shared `user://` save; a gate test wrote fixture ops into the live
    world. Each run gets a locked port block, its own data, config and temp
    dirs, and no access to your credentials from headless engine workers
    (git credentials kept only for `git lfs pull`). It took five rounds: a
    killed wrapper released the port slot under a live worker; a per-run
    config dir hid git's credential helper so LFS files stayed pointers; a
    token was still reachable through the desktop keyring until the session
    bus address pointed nowhere. That is accident-proofing, not a sandbox.
16. **Kill only your own processes, and wait loops notice a dead job.**
    `pkill -f` matched the caller's own shell; killing by the shared command
    name killed three other lanes' suites; a `pgrep -f` waiter matched itself
    and waited 20 minutes for a probe that never started. Save `$!` and use
    `kill -0`, or filter by `/proc/<pid>/cwd`.
17. **Disk and sources.** Alert below 40 GiB free; delete old exports; at
    most 2 Blender renders at once (three were OOM-killed on 32 GB); every
    source in git or LFS; every deliverable rebuilds from committed state with
    one command. An export script that deleted the parent of its output path
    could have wiped `/tmp` with every lane's locks in it: refuse output
    outside `build/`.
18. **LFS: hydrate after every rebase and fail loudly.** With smudge skipped,
    a rebase left 307 audio files as 130-byte pointers; another lane's new
    model arrived as a pointer and the import wrote `valid=false` into tracked
    `.import` files and failed unrelated tests; an LFS pull's errors were
    piped to `/dev/null`. Test and capture scripts pull runtime pointers
    before import and fail when the pull fails.
19. **Check `git status` after an import.** Overlapping imports dropped paths
    from `.import` files, and a check then hung for 28 minutes instead of
    failing, while holding the lock. Restore the tracked `.import` files and
    re-import once under `heavy.sh`.
20. **Measure performance on an idle machine, A/B interleaved, in absolute
    ms.** A 12 ms budget failed at 15 ms under other lanes' load; a flake was
    called fixed only after 76 of 76 reruns, 72 of them under 12-way load. If
    render CPU and GPU time rise together with no draw-call change, it is
    contention, not a regression.

## Coordination

21. **Lanes own disjoint paths and never edit each other's.** A patch diffed
    against a newer `main` than its base would have reverted two other lanes'
    commits. Send patches or board NOTEs instead.
22. **Claim shared files before editing; CONTRACT interfaces; wait for
    ACKs.** A CONTRACT that said "plus to the left, 60%" while the code did
    "plus to the right, 50%" was caught before a consumer used it; a contract
    that left out cleanup would have leaked meshes. Narrow claims work best:
    "CLAIM <one file> only, no harness changes".
23. **The board is append-only and conflicts on nearly every pull.** Push the
    code first, then quote the hash: hashes written before a rebase go stale.
    `git push | grep && post FACT` took grep's exit status, so a rejected push
    posted a FACT naming an unpushed hash. Never chain after `git pull
    --rebase` with `;`, never `stash && pull && pop`, check `git merge-base
    --is-ancestor <hash> origin/main` before a FACT. On a board conflict keep
    both sides, delete only the marker lines, check `git diff` adds only your
    lines.
24. **Wire every checker into `tools/test.sh`.** Checks drifted outside the
    suite again and again: creature tests, bird checks, a 219-case probe kept
    in a reports folder, the building-kit checker, weather and lamp checks.
    A reviewer flags "not wired into test.sh" as a finding.
25. **A single-process co-op test cannot see a host/client split.** The suite
    was green at 428 of 428 while a dedicated server lacked the colliders
    clients stood on. Network features need a host without client-only nodes.
26. **Messages to a busy agent: once, then the board.** A direct message to
    an agent mid-turn fails; put the ask in a board line and let the
    coordinator relay it. No retry loops.
27. **Quiet hours.** It is a shared machine with a person on it. During quiet
    hours reviews do light, read-only checks and list what to re-run later.

## Godot project invariants (lint them)

28. **Set Jolt explicitly.** The default physics setting is not Jolt unless
    the editor created the project; an agent-written `project.godot` silently
    used the old engine.
29. **Physics interpolation on, physics on the main thread, rendering method
    and main scene pinned.**
30. **No `static var` outside `@tool` scripts; build nodes in code in
    `_ready()`; keep `.tscn` files minimal.** Agents write scenes badly and
    code well.
31. **Verify API names against a `--doctool` dump of the pinned version.**
    Models remember older Godot APIs with confidence.
32. **A platform SDK (Steam) is named in exactly one file, loaded at runtime,**
    so a dedicated-server export never packs it.
33. **New `class_name` scripts need a headless `--import` before a `-s`
    script can see them.**
