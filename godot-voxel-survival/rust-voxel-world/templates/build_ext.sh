#!/usr/bin/env bash
# tools/build_ext.sh - build the gdext bridge crate and put the library where
# the .gdextension file expects it.
#
# Usage: tools/build_ext.sh [--release|--both]
# Env:   BRIDGE_CRATE (default: bridge), LIB_NAME (default: world),
#        BIN_DIR (default: game/bin)
# Writes game/bin/<platform>/lib<LIB_NAME>.<platform>[.<arch>].<debug|release>.<so|dylib>,
# the paths in templates/world.gdextension and the deploy-builds Dockerfile.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CRATE="${BRIDGE_CRATE:-bridge}"
LIB="${LIB_NAME:-world}"
BIN="$ROOT/${BIN_DIR:-game/bin}"
HEAVY="$ROOT/tools/heavy.sh"
[[ -x "$HEAVY" ]] || HEAVY=""

# Parity guard: these flags change float rounding and break hash parity.
for v in "${RUSTFLAGS:-}" "${CARGO_ENCODED_RUSTFLAGS:-}"; do
	if [[ "$v" == *target-cpu* || "$v" == *fast-math* || "$v" == *+fma* ]]; then
		echo "build_ext: refusing RUSTFLAGS with target-cpu, fast-math or +fma (breaks parity): $v" >&2
		exit 1
	fi
done

case "$(uname -s)-$(uname -m)" in
	Linux-x86_64) platform="linux"; suffix="linux.x86_64"; ext="so"; prefix="lib" ;;
	Linux-aarch64) platform="linux"; suffix="linux.arm64"; ext="so"; prefix="lib" ;;
	Darwin-arm64 | Darwin-x86_64) platform="macos"; suffix="macos"; ext="dylib"; prefix="lib" ;;
	*) echo "build_ext: unsupported host $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

build() {
	local profile="$1" flag="" dir="debug"
	if [[ "$profile" == release ]]; then flag="--release"; dir="release"; fi
	# From rust/ so .cargo/config.toml applies (it is read from the cwd).
	(cd "$ROOT/rust" && ${HEAVY:+"$HEAVY"} cargo build -p "$CRATE" $flag)
	# Cargo names the library after the crate with hyphens turned into underscores.
	local src="$ROOT/rust/target/$dir/${prefix}${CRATE//-/_}.${ext}"
	local dst="$BIN/$platform/${prefix}${LIB}.${suffix}.${profile}.${ext}"
	mkdir -p "$BIN/$platform"
	# Temp name then rename: a running Godot never maps a half-written library.
	cp "$src" "$dst.tmp.$$"
	mv -f "$dst.tmp.$$" "$dst"
	echo "build_ext: $dst"
}

case "${1:-}" in
	"") build debug ;;
	--release) build release ;;
	--both) build debug; build release ;;
	*) echo "usage: tools/build_ext.sh [--release|--both]" >&2; exit 2 ;;
esac
