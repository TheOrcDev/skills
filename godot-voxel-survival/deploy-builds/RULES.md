# deploy-builds rules

Each rule has its reason and the Long Thaw finding or measurement behind it.

## Server export

1. **Fixed export order: native extension, headless import, export.** A cold
   tree must never pack a stale or missing library. Build the release
   library and also place it under the debug name the `.gdextension` file
   maps, because the headless `--import` loads the debug entry.
2. **The export script refuses output paths outside `build/<subdir>/`.** It
   deletes the output directory first; the first version would have deleted
   `/tmp` when given a file there.
3. **Check the pack's bytes, with Python, not `strings | grep -q`.** Under
   `pipefail`, `grep -q` exits early, `strings` gets SIGPIPE and the check
   false-fails. Assert the extension path is present and every Steam string
   absent; assert no `*steam*` file in the export directory.
4. **Grep every headless import and export log for `ERROR`.** Godot reports
   script, shader and import errors and still exits 0.
5. **An excluded extension drops out of the server export cleanly; a server
   script that names its classes does not.** Keep optional classes behind
   `ClassDB.class_exists` and `load()`. Release templates also ignore
   `--script` and scene overrides, so headless checks route through the boot
   scene by a user arg.
6. **Server checks never write the live save.** Parity and ops gates take an
   explicit non-default database or run in memory.

## Container

7. **Three stages, and the art tree never enters.** Rust builder, Godot
   exporter (pinned binary and templates verified by SHA-512, only the
   Linux release template unzipped, only server-relevant project folders
   copied), slim runtime. The image needs no Git LFS and came to 271 MB.
8. **Cap build parallelism on a small VM.** `CARGO_BUILD_JOBS=2` kept a
   4 GB VM from running out of memory while the PaaS itself runs beside it.
9. **Non-root runtime with a fixed uid, `/data` owned by it.** Named volumes
   inherit the owner of the directory at first mount.
10. **All config from environment variables; nothing secret baked in.** A
    password arrives in the environment and is hashed at load.
11. **The entrypoint `exec`s the server so it is PID 1 and gets SIGTERM.**
    The bridge's signal flag is polled each tick: save, checkpoint, exit 0.
    Three open edges found in review: a SIGTERM before the handler is
    installed is ignored by PID 1 (add `init: true` or install it first);
    a final-save wait equal to the stop grace gets SIGKILLed (grace 60 s,
    wait 15 s); the exit code was 0 even when the save failed.
12. **The health check hits the game's own port.** The WebSocket front answers
    `GET /healthz` itself (200, or 503 while shutting down), so the container
    check and the PaaS probe test the real listener. Full details only to
    loopback: the public payload once leaked the world seed.
13. **Size limits from measurement.** Idle server 193 MiB RSS; 8 bots (4 ENet,
    4 WebSocket) 194 MiB at 0.5% CPU; limit set at 1,280 MiB.

## Hosting

14. **`ufw` does not filter Docker-published ports.** Docker rewrites the
    destination before ufw's input chain, so `ufw delete allow <port>` did
    nothing and the PaaS's admin sign-up page stayed reachable from the
    internet until someone claimed it (and that admin has root over SSH). Add
    `DOCKER-USER` drop rules for the PaaS UI ports before installing it, and do
    first-run setup through an SSH tunnel.
15. **Recreate, not rolling updates, for a single-writer save.** A rolling
    update loads `world.db` while the old container writes its final save.
    Or take an exclusive lock file in `/data` at boot.
16. **Publish UDP for native clients directly; keep the WebSocket port
    internal behind the proxy's TLS on 443.**
17. **Trust only the proxy's own network for `X-Forwarded-For`.** Trusting all
    private ranges lets any container on the proxy network forge it.
18. **Back up with `sqlite3 <db> ".backup '<dest>'"`, never by copying the
    file.** WAL mode keeps three files. Find the volume by its name or
    label: the PaaS names images by id, so a cron that matched the image name
    matched nothing and failed silently. Keep 14 days, alert when the newest
    is older than about 26 hours, test a restore once, and prune images
    weekly so build layers do not fill a 40 GB disk.
19. **A bootstrap script is idempotent and has a `--check` dry run.** Updates
    without auto-reboot, fail2ban, a sudo deploy user, keys-only SSH that
    refuses to disable passwords when no key is installed, default-deny
    firewall plus the game's UDP port, swap, the PaaS pinned with auto-update
    off.

## Web export

20. **Every web override is scoped by feature tag, and a desktop test asserts
    the desktop values.** `rendering_method.web="gl_compatibility"`, web-only
    anti-aliasing and audio settings, a `web.wasm32` line in the
    `.gdextension`, `OS.has_feature("web")` at runtime, `cfg(target_arch =
    "wasm32")` in Rust. A seeded fault proved it: stripping one `.web` suffix
    turned the desktop build into Compatibility and a desktop test caught it.
21. **Single-threaded export unless you must have threads.** No COOP/COEP
    headers, no `SharedArrayBuffer`, works on any static host. The Rust side
    then runs without a thread pool: jobs run inline, no lock may be held
    across a submit (inline would deadlock), every `thread::spawn` is guarded.
    Meshing is inline, so imports are throttled harder on web.
22. **Patches to dependencies are verified, not just applied.** The gdext
    release used assumed 8-byte alignment on wasm32; the build copies the
    resolved crate, rewrites the attribute, and fails if the expected text is
    not found exactly once. The first version used a bare `sed` and a glob that
    could match several registry copies. The same goes for the one-line
    patch to the generated `index.js` that adds a missing C++ exception tag:
    check the anchor, patch, and have the deploy check the patch is present.
23. **Never ship an LFS pointer.** Skip-smudge clones and rebases leave text
    pointers that Godot packs as data. Pull LFS for the export inputs, fail if
    any pointer remains, and grep the final pack for the LFS spec string.
24. **Desktop-only files go in the web preset's exclude filter,** with a test:
    tests, GUT, Steam, QA scenarios, check scripts, server scenes, unused
    audio, the desktop boot image.
25. **Size and caching decide the host.** A cold load was 416 MB (pack 361 MB,
    engine wasm 44 MB, extension 7 MB); a 100 GB a month free tier breaks
    after about 240 cold loads. `max-age=0, must-revalidate` (so a deploy is
    visible at once) caches nothing. Plan content-hashed immutable files plus
    Brotli, and strip desktop-only assets.
26. **The loading cover fails closed on template drift.** It swaps the
    template's splash for a small cover (at most 400 KB, enforced) and a
    subset title font, and refuses to touch `index.html` when the template
    changed (not exactly one splash, no `</head>`, no progress element).

## Web renderer and performance

27. **Compatibility is a different look and a different cost.** Measured
    traps: ambient from an unset colour went black in a scene that skipped
    the day setup (face brightness 37 against 73 on desktop); a light with
    `shadow_enabled=true` kept a shadow pass alive even when dark, costing
    6.25 ms (21%) a frame on web against 0.5 ms on desktop; an idle system
    fired 16,857 empty raycasts and 9 texture uploads at startup; gamma and
    anti-aliasing differ. Compile-check shaders under both renderers and keep
    a separate web frame budget.
28. **Count WebGL program links during play.** A late link is a visible hitch
    (the first lamp lit on web took 925 ms). Hook `linkProgram` in the browser
    check and fail on any link inside the measured window; fix with a warm-up
    node that draws every gameplay shader and light combination once behind
    the loading cover.
29. **Headless Chromium on a software rasteriser caps textures at 8,192 px.**
    Wider textures draw black. Use the GPU path for look checks.
30. **A release web build ignores launch arguments.** A probe must be added
    to a staged copy of the client, never to the deployed one.

## Continuous deploy

31. **Settle, throttle, newest only.** Wait until a new head is stable for
    60 s, deploy at most once per 20 minutes (hosts cap deployments a day),
    always take the newest commit, never a queue.
32. **Skip heads that change nothing the build reads,** with a test that the
    path list includes the web tools folder.
33. **Run the build script from the deployer's copy,** piped over SSH, not the
    copy inside the commit being built.
34. **One heavy-lock hold for the whole remote build,** so it queues behind
    GPU captures once, not once per step, and every step under a timeout.
35. **Check the live bytes, then roll back.** `HEAD` of the pack has the
    expected length and cache header, a range read of its last 64 KiB matches
    byte for byte, the script's hash matches, `index.html` loads it. On
    failure promote the last good deployment.
36. **The loop redacts secret-looking strings from its log, refuses a second
    instance, and kills only its own children on timeout.** It does not run
    the tests: lanes push only after `test.sh` passes.
