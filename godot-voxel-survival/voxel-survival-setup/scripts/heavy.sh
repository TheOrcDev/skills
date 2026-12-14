#!/usr/bin/env bash
# heavy.sh - run a CPU-heavy job (Blender bake, cargo build, Godot import or
# export) niced and under gpu_lock.sh --shared, so it never runs beside a
# frame-time capture and never starves one that queued first.
#
# Why: on a machine whose GPU is integrated, an all-core CPU burst steals the
# GPU's clocks and memory bandwidth. One Blender bake during a capture took the
# render thread from 1 ms to 15-20 ms a frame and failed a 60 ms latency check.
#
# Usage: heavy.sh <command> [args...]
# Never wrap a windowed (GPU) run in this: use gpu_lock.sh --exclusive or --gpu.
set -euo pipefail
if [[ $# -lt 1 ]]; then
	echo "usage: heavy.sh <command> [args...]" >&2
	exit 2
fi
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NICE=(nice -n "${HEAVY_NICE:-10}")
if [[ -n "${GPU_LOCK_HELD:-}" || -n "${HEAVY_LOCK_HELD:-}" ]] || ! command -v flock >/dev/null 2>&1; then
	exec "${NICE[@]}" "$@"
fi
exec "$HERE/gpu_lock.sh" --shared --label "$1" -- "${NICE[@]}" "$@"
