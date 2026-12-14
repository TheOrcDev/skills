# Headless dedicated server for a Godot 4.7 + Rust gdext game.
# Build context: the repository root.
#   docker build -f tools/server/Dockerfile -t <game>-server .
# Needs no Git LFS: the server preset excludes the art, and so does this file.
#
# Fill in: <bridge-crate> (the package name), <bridge_crate> (the same with
# underscores), <lib> (as in rust-voxel-world/templates/world.gdextension), <game>,
# the Godot version and both SHA-512
# values (copy them from the official release page; never skip the check).

# --- 1. Rust extension ---------------------------------------------------------
FROM rust:1-slim-trixie AS rust-builder
RUN apt-get update && apt-get install -y --no-install-recommends clang mold pkg-config ca-certificates \
	&& rm -rf /var/lib/apt/lists/*
WORKDIR /src/rust
COPY rust/Cargo.toml rust/Cargo.lock ./
COPY rust/.cargo ./.cargo
COPY rust/crates ./crates
# A small VM runs the PaaS beside this build: cap the jobs or it runs out of memory.
ARG CARGO_BUILD_JOBS=2
RUN CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS} cargo build --release --locked -p <bridge-crate>

# --- 2. Pinned Godot export ----------------------------------------------------
FROM debian:trixie-slim AS godot-exporter
ARG GODOT_VERSION=4.7.2-stable
ARG GODOT_TEMPLATES_DIR=4.7.2.stable
ARG GODOT_BIN_SHA512=<sha512 of Godot_v${GODOT_VERSION}_linux.x86_64.zip>
ARG GODOT_TPL_SHA512=<sha512 of Godot_v${GODOT_VERSION}_export_templates.tpz>
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip python3 \
	&& rm -rf /var/lib/apt/lists/*
RUN set -eux; \
	base="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}"; \
	curl -fsSL "$base/Godot_v${GODOT_VERSION}_linux.x86_64.zip" -o /tmp/godot.zip; \
	echo "${GODOT_BIN_SHA512}  /tmp/godot.zip" | sha512sum -c -; \
	unzip -q /tmp/godot.zip -d /tmp/godot; \
	mv /tmp/godot/Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot; chmod +x /usr/local/bin/godot; \
	curl -fsSL "$base/Godot_v${GODOT_VERSION}_export_templates.tpz" -o /tmp/tpl.tpz; \
	echo "${GODOT_TPL_SHA512}  /tmp/tpl.tpz" | sha512sum -c -; \
	dest="/root/.local/share/godot/export_templates/${GODOT_TEMPLATES_DIR}"; mkdir -p "$dest"; \
	unzip -q -j /tmp/tpl.tpz templates/linux_release.x86_64 templates/version.txt -d "$dest"; \
	rm -rf /tmp/godot /tmp/godot.zip /tmp/tpl.tpz
WORKDIR /src
# Only what the server preset exports. Never game/assets: no LFS, smaller context.
COPY game/project.godot game/export_presets.cfg /src/game/
COPY game/bin/<lib>.gdextension /src/game/bin/
COPY game/content /src/game/content
COPY game/scenes /src/game/scenes
COPY game/src /src/game/src
RUN mkdir -p /src/game/bin/linux /out
# Cargo names the library after the crate with hyphens as underscores (my-bridge -> libmy_bridge.so).
COPY --from=rust-builder /src/rust/target/release/lib<bridge_crate>.so /src/game/bin/linux/lib<lib>.linux.x86_64.release.so
# The headless import loads the debug entry of the .gdextension: give it the same library.
RUN cp /src/game/bin/linux/lib<lib>.linux.x86_64.release.so /src/game/bin/linux/lib<lib>.linux.x86_64.debug.so
RUN set -eux; \
	godot --headless --path /src/game --import 2>&1 | tee /tmp/import.log; \
	! grep -E '^(SCRIPT |SHADER )?ERROR' /tmp/import.log; \
	godot --headless --path /src/game --export-release "Linux server" /out/<game>-server.x86_64 2>&1 | tee /tmp/export.log; \
	! grep -E '^(SCRIPT |SHADER )?ERROR' /tmp/export.log; \
	test -s /out/<game>-server.x86_64; test -s /out/<game>-server.pck; \
	! find /out -iname '*steam*' | grep -q .; \
	python3 -c 'import sys; d=open("/out/<game>-server.pck","rb").read(); \
assert b"<lib>.gdextension" in d, "extension missing"; \
assert b"addons/godotsteam" not in d, "steam leaked"; \
print("SERVER_EXPORT_VERIFIED")'

# --- 3. Runtime ----------------------------------------------------------------
FROM debian:trixie-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl sqlite3 \
	&& rm -rf /var/lib/apt/lists/* \
	&& groupadd --gid 10001 game && useradd --uid 10001 --gid 10001 --home-dir /app --shell /usr/sbin/nologin game \
	&& mkdir -p /app /data && chown -R game:game /app /data
COPY --from=godot-exporter --chown=game:game /out/ /app/
COPY --chown=game:game tools/server/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh /app/<game>-server.x86_64
USER game
WORKDIR /app
# Every setting comes from the environment at run time. No secrets here.
ENV DATA_DIR=/data \
    UDP_PORT=<udp-port> \
    WS_PORT=<ws-port> \
    MAX_PLAYERS=8 \
    AUTOSAVE_S=60 \
    STARTER_KIT=false
VOLUME ["/data"]
EXPOSE <ws-port>/tcp <udp-port>/udp
HEALTHCHECK --interval=15s --timeout=5s --start-period=15s --retries=3 \
	CMD curl -fsS "http://127.0.0.1:${WS_PORT}/healthz" >/dev/null || exit 1
STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
