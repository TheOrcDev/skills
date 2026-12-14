---
name: deploy-builds
description: Ships a Godot 4.7 plus Rust gdext co-op game two ways from one project. A headless dedicated server in a three-stage Docker image (Rust build, pinned Godot export with byte checks on the pack, non-root runtime with a health check, a data volume and a clean SIGTERM save) deployed through a Coolify-style self-hosted PaaS behind TLS, with backups and the firewall traps. And a single-threaded web export (Compatibility renderer, gdext on wasm32 with verified patches, a loading cover, no LFS pointers in the pack) pushed live by a continuous-deploy loop that health-checks the live bytes and rolls back. Use when packaging or deploying the server, building or deploying the web build, when the web build looks or runs differently from desktop, or when the user says "dedicated server", "Docker", "Coolify", "VPS", "web export", "browser build", "WebGL", "Vercel" or "deploy".
---

# deploy-builds

Two products leave the same `game/` folder: a server binary that runs with no
GPU and no art, and a browser build that runs with no threads and a
different renderer. Both fail in ways the editor never shows, so both are
proved by what is actually in the pack and what actually answers on the
live host.

Read [RULES.md](RULES.md) first. Recipes are in [WORKFLOW.md](WORKFLOW.md).
Templates: [Dockerfile](templates/Dockerfile),
[entrypoint.sh](templates/entrypoint.sh),
[compose.yml](templates/compose.yml),
[webgl-link-probe.js](templates/webgl-link-probe.js). Every host, domain
and port in them is a placeholder.

## Server

```
export preset "Linux server" (dedicated_server=true; excludes assets/, client code, Steam)
  -> docker build: rust builder -> pinned Godot (SHA-512 checked) exports, pack byte-checked -> non-root runtime
  -> run: /data volume, env config, /healthz on the WS port, SIGTERM -> save -> exit 0
  -> PaaS: compose build pack, TLS on 443 to the WS port, UDP published directly, Recreate not rolling
  -> backups with sqlite3 .backup, found by volume name; alert when stale
```

## Web

```
build_web.sh: LFS pulled and checked -> host extension (for import) -> gdext for wasm32 (exact-once patches)
  -> headless import + export "Web" (logs grepped for ERROR) -> loading cover -> exception-tag patch
  -> required files non-empty -> atomic swap into the output dir
CD loop: new main head, settled 60 s -> path filter -> remote build -> deploy -> byte-exact live check -> rollback on failure
browser check: real-GPU Chromium, late WebGL program links counted, console errors 0, play a minute
```

## Hard gates

1. The server pack contains the extension and no Steam strings, the export
   directory has no Steam files, and the build log has no `ERROR` line
   (Godot exits 0 after import and shader errors).
2. `kill -TERM` on the container's process prints the save and exits 0; a
   restarted container keeps the world.
3. The health endpoint answers through the proxy and leaks no seed.
4. The web pack has no Git LFS pointer text and no desktop-only files; the
   gdext patches were applied exactly once.
5. After every web deploy the live `index.pck` matches the built one by size
   and by a byte-range read, or the previous deployment is promoted back.
6. Both renderers are checked for every look change (see
   [matte-look](../matte-look/SKILL.md)): the web build is a different
   renderer, not a smaller copy.

## Do not

- Do not copy the art tree into the server image: the server never needs it,
  and the build then needs no LFS.
- Do not trust `ufw` to close a Docker-published port.
- Do not let two server containers open one save (no rolling updates).
- Do not copy a live SQLite file; use `.backup`.
- Do not deploy a web build you did not export from a clean, LFS-checked tree.
- Do not commit hosts, IPs, ports of a live server, or tokens. Config comes
  from environment variables set in the PaaS.

The network protocol is in [coop-netcode](../coop-netcode/SKILL.md). Back to
[the collection](https://github.com/TheOrcDev/skills/tree/main/godot-voxel-survival).
