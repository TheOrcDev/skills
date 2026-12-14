#!/usr/bin/env bash
# tools/godot.sh - the pinned Godot against game/, with the GPU lock taken for
# you. Headless runs use the dummy renderer and take no lock; a windowed run
# takes --exclusive (its timing may be measured); a Movie Maker run
# (--write-movie with --fixed-fps) takes only --gpu, since its frames do not
# depend on how busy the CPU is.
#
# Why: 3 of 3 failing frame-time captures on the shared build box overlapped
# another lane's windowed Godot that held no lock; 0 of 9 clean ones did.
#
# Usage: tools/godot.sh --headless --import
#        tools/godot.sh --write-movie out.avi --fixed-fps 30 -- --qa=film
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$(command -v "godot-${GODOT_VERSION:-4.7.2}" || command -v godot || true)}"
if [[ ! -x "$GODOT_BIN" ]]; then
	echo "godot.sh: no Godot ${GODOT_VERSION:-4.7.2} found (set GODOT_BIN)" >&2
	exit 1
fi
headless=0
movie=0
for a in "$@"; do
	case "$a" in
		--) break ;;                    # the game's own args follow; they are not Godot's
		--headless) headless=1 ;;
		--write-movie | --write-movie=*) movie=1 ;;
	esac
done
if [[ $headless -eq 0 ]] && command -v flock >/dev/null 2>&1; then
	if [[ $movie -eq 1 ]]; then
		exec "$ROOT/tools/gpu_lock.sh" --gpu --label godot:movie -- "$GODOT_BIN" --path "$ROOT/game" "$@"
	fi
	exec "$ROOT/tools/gpu_lock.sh" --exclusive --label godot -- "$GODOT_BIN" --path "$ROOT/game" "$@"
fi
exec "$GODOT_BIN" --path "$ROOT/game" "$@"
