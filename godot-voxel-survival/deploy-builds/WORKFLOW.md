# deploy-builds workflow

Placeholders: `<game>` the export name, `<udp-port>` the native client port,
`<ws-port>` the WebSocket and health port, `<play-host>` the public
hostname, `<deploy-user>` the server's sudo user.

## 1. Server export, locally

```sh
tools/export.sh "Linux server" build/export/server/<game>-server.x86_64
# builds the extension (debug for import, release for export), imports, exports,
# byte-checks the pack, prints EXPORT OK: <path>
build/export/server/<game>-server.x86_64 --headless -- \
  --world-db="$PWD/build/tmp/smoke.db" --seed=42 --port=<udp-port> --ws-port=<ws-port>
# expect: SERVER_BOOT dedicated_server=true, SERVER_BRIDGE ready, SERVER_NET listening, no ERROR
curl -fsS http://127.0.0.1:<ws-port>/healthz
kill -TERM <pid>   # expect SERVER_SHUTDOWN reason=SIGTERM, SERVER_SAVE, exit 0
```

The pack check, in Python (never `strings | grep -q` under `pipefail`):

```sh
python3 - "$PCK" <<'EOF'
import sys
data = open(sys.argv[1], "rb").read()
assert b"res://bin/world.gdextension" in data, "extension missing from the pack"
for bad in (b"addons/godotsteam", b"steam_transport.gd"):
    assert bad not in data, f"{bad!r} leaked into the server pack"
print("SERVER_PACK_OK")
EOF
```

## 2. The image

[templates/Dockerfile](templates/Dockerfile): Rust builder, Godot exporter
(pin the version, fill in the SHA-512 of the official binary and template
archives yourself, from the release page), runtime. Build and run it
locally first:

```sh
docker build -f tools/server/Dockerfile -t <game>-server .
docker run --rm -e WS_PORT=<ws-port> -e UDP_PORT=<udp-port> -v game-data:/data \
  -p <udp-port>:<udp-port>/udp -p 127.0.0.1:<ws-port>:<ws-port> <game>-server
docker stop -t 60 <container>      # must log the save and exit 0
docker run ... (again)             # the world is still there
```

[templates/compose.yml](templates/compose.yml) adds restart policy, the stop
grace (longer than the final-save wait), memory and CPU limits, `init: true`,
the WebSocket port exposed only to the proxy, UDP published, the volume and
the health check.

## 3. The host (a Coolify-style PaaS on a small VM)

1. Bootstrap, idempotent, with `--check` first: updates, fail2ban, sqlite3,
   a sudo `<deploy-user>` with your key, keys-only SSH (refuse if no key is
   installed), firewall default deny plus SSH, 80, 443 and `<udp-port>/udp`,
   a swap file.
2. **Before installing the PaaS**, drop its UI ports in `DOCKER-USER` and
   persist the rule; `ufw` cannot close a Docker-published port:

   ```sh
   iptables -I DOCKER-USER -p tcp --dport <paas-ui-port> -j DROP
   iptables -I DOCKER-USER -i lo -j ACCEPT
   ```

   Do the first admin sign-up through `ssh -L`.
3. App: "Docker Compose" build pack pointing at the compose file; put the
   domain on the WebSocket service so the proxy terminates TLS on 443 and
   forwards to `<ws-port>`; set every environment value in the PaaS UI;
   deployment strategy Recreate.
4. No domain yet? A wildcard-DNS service that maps a name with the dashed IP
   to that IP works with ACME HTTP-01; moving to a real domain later is an A
   record and one field.
5. Verify: `curl -fsS https://<play-host>/healthz` (no seed in the public
   answer); a desktop client over UDP and a browser over WSS see each other;
   restart the container and the world remains.
6. Backups from cron on the host:

   ```sh
   vol="$(docker volume ls -q --filter label=<compose-project-label> | grep data)"
   dir="$(docker volume inspect -f '{{.Mountpoint}}' "$vol")"
   sqlite3 "$dir/world.db" ".backup '/var/backups/<game>/world-$(date +%F).db'" && gzip -f /var/backups/<game>/world-*.db
   find /var/backups/<game> -name '*.gz' -mtime +14 -delete
   ```

   Plus an alert when the newest backup is older than 26 hours, one test
   restore, and a weekly `docker image prune -f`.

## 4. Web build

`tools/heavy.sh tools/build_web.sh build/web`:

1. `exec </dev/null` and no-prompt git settings: a build must never wait on a
   credential prompt.
2. Activate the pinned emsdk; a separate cargo target dir for web.
3. `git lfs pull --include="game/**"`; fail on any remaining pointer.
4. Build the host extension so the headless editor can register the Rust
   classes during import.
5. Copy the Rust workspace to a fresh `build/web-rust`, apply each dependency
   patch with an exact-once check, build `wasm32-unknown-emscripten` release
   with the gdext wasm features, copy the `.wasm` into `game/bin/web/`.
6. Headless import, export the "Web" preset to a stage directory; grep both
   logs for `ERROR:`.
7. Fail if desktop-only files were exported; install the loading cover; check
   every required file is non-empty.
8. Patch `index.js` after confirming its anchor.
9. Swap the stage into the output only if the output is empty or a previous
   web export; restore on failure. Print `Web export ready in <out>`.

Serve it locally with the same headers the host will send and run the
browser check before any deploy.

## 5. Browser check

Playwright (or any CDP driver) with Chromium on the GPU path:

```
--use-gl=angle --use-angle=vulkan --enable-features=Vulkan --ignore-gpu-blocklist --disable-software-rasterizer
```

- Add [templates/webgl-link-probe.js](templates/webgl-link-probe.js) as an
  init script; read `window.__glLinks` at the end and fail on any link inside
  the measured window.
- The game prints structured console lines (start and end markers, timings,
  stills as base64); the driver saves them and exits on the end marker.
- Check: 0 console errors, the engine banner names Compatibility and
  single-threaded, `crossOriginIsolated` is false, a character is created,
  spawns on terrain, and moves on colliders.

## 6. Continuous deploy (no CI secrets)

The machine that holds the static host's login runs a loop; the build box
builds.

```
every 2 min: git ls-remote <repo> refs/heads/main
  new head stable 60 s, last deploy > 20 min ago, touches a build path?
  ssh -o BatchMode=yes <build-box> bash -s -- <sha> < tools/web_cd/remote_build.sh
     (persistent worktree, checkout -f --detach, clean keeping caches, LFS pull + pointer check,
      one heavy.sh hold for extension + import + web build, each step under timeout,
      last line: CD_OK <dir> <pack bytes>)
  rsync to <sha>.partial, rename on success, keep the newest 2
  deploy --prod; parse the deployment URL
  live check x10 every 15 s: pack HEAD length + cache header, last-64-KiB range read byte-equal,
     index.js hash equal, index.html references it
  fail -> promote the last good deployment
  write status JSON (last good sha, push-to-live seconds), one notification per deploy
```

A single-instance lock, a log with secret-looking strings redacted, and
children killed by process group on timeout.
