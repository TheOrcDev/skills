#!/usr/bin/env bash
# gpu_lock.sh - one fair lock for a shared build box's GPU and CPU.
#
# Many agents share one machine. A frame-time proof is worthless if a Blender
# bake or a cargo build ran beside it, and a capture is worthless if another
# windowed Godot drew on the same GPU. This wraps a command in the right hold:
#
#   --exclusive  A quiet machine: one GPU job and no --shared job beside it.
#                For anything whose numbers or timing must be clean: FPS proofs,
#                real-time films of the exported client, uncapped measurements.
#   --gpu        The GPU alone: one GPU job at a time, --shared jobs keep running.
#                Only for output that is identical however busy the CPU is, such
#                as Godot Movie Maker footage (--write-movie with --fixed-fps).
#   --shared     CPU-heavy work (Blender, cargo, Godot import/export). Runs beside
#                other --shared jobs and beside --gpu; waits for --exclusive.
#
# Order is first come, first served: each job takes a numbered ticket and waits
# only for earlier live tickets it conflicts with. A plain writer-preferring
# lock let a chain of captures starve queued builds for half an hour; plain
# readers-first starves captures. Tickets of dead processes are reaped.
#
# The lock file descriptors are closed in the child, so a daemon the job leaves
# behind (a compositor, a language server) never holds the lock.
#
# Usage:
#   gpu_lock.sh --exclusive|--gpu|--shared [--label NAME] -- <cmd> [args...]
#
# Environment:
#   GPU_LOCK_PATH   lock file (default /tmp/game-gpu.lock); every worktree and
#                   every agent on the machine must use the same path.
#   GPU_LOCK_HELD, GPU_RENDER_HELD, HEAVY_LOCK_HELD
#                   set by this script for the child; nested calls skip the
#                   lock they already hold. An --exclusive request inside a
#                   --shared or --gpu job fails fast (exit 2) instead of
#                   deadlocking on itself.
set -euo pipefail

LOCK="${GPU_LOCK_PATH:-/tmp/game-gpu.lock}"
QUEUE="${LOCK}.queue"
TICKET=""

pid_start() {
	# Start time of a pid (field 22 of /proc/<pid>/stat), so a reused pid does not
	# keep a dead ticket alive. Empty when the process is gone or a zombie.
	local stat rest
	if [[ ! -d /proc/self ]]; then
		kill -0 "$1" 2>/dev/null && echo 0
		return 0
	fi
	stat="$(cat "/proc/$1/stat" 2>/dev/null)" || return 0
	rest="${stat##*) }"
	local -a f
	read -r -a f <<< "$rest"
	case "${f[0]:-}" in Z | X | x) return 0 ;; esac
	echo "${f[19]:-0}"
}

ticket_take() {
	local kind="$1" n start
	mkdir -p "$QUEUE"
	exec 6>>"$QUEUE/.seq.lock"
	flock -x 6
	n="$(cat "$QUEUE/.seq" 2>/dev/null || echo 0)"
	[[ "$n" =~ ^[0-9]+$ ]] || n=0
	n=$((10#$n + 1))
	echo "$n" > "$QUEUE/.seq"
	start="$(pid_start "$$")"
	TICKET="$QUEUE/$(printf '%012d' "$n").$$.${start:-0}.$kind"
	: > "$TICKET"
	exec 6>&-
}

ticket_wait() {
	local mode="$1" label="$2" mine="${TICKET##*/}" said=0 f name ahead seq pid start kind now
	while true; do
		ahead=""
		for f in "$QUEUE"/[0-9]*; do
			[[ -e "$f" ]] || continue
			name="${f##*/}"
			[[ "$name" < "$mine" ]] || break
			IFS=. read -r seq pid start kind <<< "$name"
			now="$(pid_start "$pid")"
			if [[ -z "$now" || ( "$start" != "0" && "$now" != "$start" ) ]]; then
				rm -f "$f"          # its process is gone: reap it
				continue
			fi
			case "$mode:$kind" in
				exclusive:* | gpu:exclusive | gpu:gpu | shared:exclusive) ahead="$name"; break ;;
			esac
		done
		[[ -z "$ahead" ]] && return 0
		if [[ "$said" -eq 0 ]]; then
			echo "gpu_lock: $label ($mode) queued behind ticket $ahead" >&2
			said=1
		fi
		sleep 0.2
	done
}

ticket_drop() {
	if [[ -n "$TICKET" ]]; then rm -f "$TICKET"; fi
	TICKET=""
}

# Three flocks, always taken in this order (deadlock-free):
#   fd 8 ${LOCK}.writers  -s while an exclusive waits or runs; shared jobs pass it -x
#   fd 9 ${LOCK}          -x for exclusive, -s for shared and gpu
#   fd 7 ${LOCK}.render   -x for gpu (one GPU job at a time)
shared_flocks() {
	exec 8>"${LOCK}.writers"
	flock -x 8
	exec 9>"$LOCK"
	flock -s 9 8>&-
	exec 8>&-
}

mode=""
label=""
while [[ $# -gt 0 ]]; do
	case "$1" in
		--exclusive) mode=exclusive; shift ;;
		--gpu) mode=gpu; shift ;;
		--shared) mode=shared; shift ;;
		--label) label="${2:-}"; shift 2 ;;
		--) shift; break ;;
		*) break ;;
	esac
done
if [[ -z "$mode" || $# -lt 1 ]]; then
	echo "usage: gpu_lock.sh --exclusive|--gpu|--shared [--label NAME] -- <cmd> [args...]" >&2
	exit 2
fi
label="${label:-$1}"

if ! command -v flock >/dev/null 2>&1; then
	# macOS has no flock(1): run unlocked and say so.
	echo "gpu_lock: flock not found, running $label without a lock" >&2
	exec "$@"
fi

trap 'ticket_drop' EXIT
render_fd=0
case "$mode" in
	exclusive)
		if [[ -n "${GPU_LOCK_HELD:-}" ]]; then exec "$@"; fi
		if [[ -n "${HEAVY_LOCK_HELD:-}" || -n "${GPU_RENDER_HELD:-}" ]]; then
			echo "gpu_lock: refusing --exclusive ($label) inside a --shared or --gpu job: it would wait on itself" >&2
			exit 2
		fi
		ticket_take exclusive
		ticket_wait exclusive "$label"
		exec 8>"${LOCK}.writers"
		flock -s 8
		exec 9>"$LOCK"
		flock -x 9 8>&-
		export GPU_LOCK_HELD=1
		;;
	gpu)
		if [[ -n "${GPU_LOCK_HELD:-}" || -n "${GPU_RENDER_HELD:-}" ]]; then exec "$@"; fi
		if [[ -z "${HEAVY_LOCK_HELD:-}" ]]; then
			ticket_take gpu
			ticket_wait gpu "$label"
			shared_flocks
			export HEAVY_LOCK_HELD=1
		fi
		exec 7>"${LOCK}.render"
		flock -x 7 8>&- 9>&-
		render_fd=1
		export GPU_RENDER_HELD=1
		;;
	shared)
		if [[ -n "${GPU_LOCK_HELD:-}" || -n "${HEAVY_LOCK_HELD:-}" ]]; then exec "$@"; fi
		ticket_take shared
		ticket_wait shared "$label"
		shared_flocks
		export HEAVY_LOCK_HELD=1
		;;
esac
ticket_drop

# Run the job with the lock fds closed in it, forward signals, keep its exit code.
child=""
forward() { [[ -n "$child" ]] && kill "-$1" "$child" 2>/dev/null || true; }
trap 'forward TERM' TERM
trap 'forward INT' INT
trap 'forward HUP' HUP
pre=()
if env --default-signal=INT -- true 2>/dev/null; then
	pre=(env --default-signal=INT,QUIT --)   # background jobs otherwise ignore Ctrl-C
fi
if [[ "$render_fd" -eq 1 ]]; then
	"${pre[@]}" "$@" 7>&- 8>&- 9>&- &
else
	"${pre[@]}" "$@" 8>&- 9>&- &
fi
child=$!
rc=0
while true; do
	rc=0
	wait "$child" || rc=$?
	kill -0 "$child" 2>/dev/null || break
done
exit "$rc"
