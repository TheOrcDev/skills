#!/usr/bin/env bash
# tools/capture.sh - prove a scenario in the EXPORTED RELEASE client in a
# real-GPU window, under the exclusive GPU lock, and judge it.
#
# Usage:
#   tools/capture.sh <scenario> [--skip-export] [--res=1280x720] [--timeout=300]
#                    [--mode=movie --fps=30] [-- <extra game args>]
# Env:
#   CLIENT_PRESET (default "Linux client"), CLIENT_BIN (default build/export/client/game.x86_64)
#   FRAME_P99_MS (default 25), FRAME_MAX_MS (default 50)
# Needs, beside it in tools/: export.sh, gpu_lock.sh, frame_stats.py,
# contact_sheet.sh (all in this skill). Python 3 with Pillow, and ffmpeg.
# --res sets the window for client runs; in movie mode it is written to a
# temporary override.cfg, because Movie Maker ignores --resolution.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[[ $# -ge 1 ]] || { echo "usage: tools/capture.sh <scenario> [options]" >&2; exit 2; }
SCENARIO="$1"; shift
ORIG=("$SCENARIO" "$@")
MODE=client; RES=1280x720; FPS=30; TIMEOUT=300; SKIP_EXPORT=0; EXTRA=()
while [[ $# -gt 0 ]]; do
	case "$1" in
		--skip-export) SKIP_EXPORT=1 ;;
		--res=*) RES="${1#*=}" ;;
		--timeout=*) TIMEOUT="${1#*=}" ;;
		--mode=*) MODE="${1#*=}" ;;
		--fps=*) FPS="${1#*=}" ;;
		--) shift; EXTRA+=("$@"); break ;;
		*) EXTRA+=("$1") ;;
	esac
	shift
done
BIN="${CLIENT_BIN:-$ROOT/build/export/client/game.x86_64}"
OUT="$ROOT/build/capture/$SCENARIO"
[[ "$MODE" == movie ]] && OUT="$OUT-movie"

# Take the lock in a holder process, then re-run ourselves inside it.
# Client timings need a quiet machine; Movie Maker frames do not depend on load.
if [[ -z "${GPU_LOCK_HELD:-}" && -z "${GPU_RENDER_HELD:-}" ]] && command -v flock >/dev/null; then
	lockmode=--exclusive
	[[ "$MODE" == movie ]] && lockmode=--gpu
	exec "$ROOT/tools/gpu_lock.sh" "$lockmode" --label "capture:$SCENARIO" -- "$0" "${ORIG[@]}"
fi

avail="$(df -BG --output=avail "$ROOT" | tail -1 | tr -dc 0-9)"
[[ -n "$avail" && "$avail" -lt 40 ]] && echo "WARNING: ${avail} GiB free (< 40)" >&2

if [[ $SKIP_EXPORT -eq 0 ]]; then
	"$ROOT/tools/export.sh" "${CLIENT_PRESET:-Linux client}" "$BIN"
fi
[[ -x "$BIN" ]] || { echo "capture: no exported client at $BIN" >&2; exit 1; }

rm -rf "$OUT"; mkdir -p "$OUT"

args=(--audio-driver Dummy)
if [[ "$MODE" == movie ]]; then
	# Movie Maker records the project's VIEWPORT size and ignores --resolution.
	# An exported game reads override.cfg from beside its executable: set the
	# viewport there for this run only, and always remove it afterwards.
	OVERRIDE="$(dirname "$BIN")/override.cfg"
	[[ -e "$OVERRIDE" ]] && { echo "capture: $OVERRIDE already exists; remove it first" >&2; exit 1; }
	printf '[display]\n\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n' \
		"${RES%x*}" "${RES#*x}" > "$OVERRIDE"
	trap 'rm -f "$OVERRIDE"' EXIT
	args+=(--write-movie "$OUT/movie.avi" --fixed-fps "$FPS")
else
	args+=(--resolution "$RES")
fi
rc=0
timeout -k 10 "$TIMEOUT" "$BIN" "${args[@]}" -- --qa="$SCENARIO" --qa-out="$OUT" \
	"${EXTRA[@]}" > "$OUT/log.txt" 2>&1 || rc=$?

# Godot can print errors and still exit 0: scan the log. Allow-list known
# benign teardown lines by exact pattern only (add yours here, one per line).
ALLOW='^(WARNING: ObjectDB instances leaked at exit|ERROR: [0-9]+ resources still in use at exit)'
if grep -E 'SCRIPT ERROR|^ERROR|Segmentation fault|Program crashed|handle_crash' "$OUT/log.txt" | grep -Ev "$ALLOW"; then
	echo "CAPTURE FAIL: errors in $OUT/log.txt" >&2; exit 1
fi
if [[ $rc -ne 0 ]] || ! grep -q '^QA RESULT PASS' "$OUT/log.txt"; then
	grep -E '^QA (FAIL|RESULT|CANNOT)' "$OUT/log.txt" >&2 || true
	echo "CAPTURE FAIL: rc=$rc (see $OUT/log.txt)" >&2; exit 1
fi

if [[ "$MODE" == movie ]]; then
	ffmpeg -v error -y -i "$OUT/movie.avi" -c:v libx264 -pix_fmt yuv420p -crf 18 "$OUT/movie.mp4"
	rm -f "$OUT/movie.avi"
	"$ROOT/tools/contact_sheet.sh" "$OUT/movie.mp4" "$OUT/sheet.jpg" >/dev/null
	echo "MOVIE OK: $OUT/movie.mp4 (sheet: $OUT/sheet.jpg)"
	exit 0
fi

python3 - "$OUT/metrics.json" <<'EOF'
import json, sys
m = json.load(open(sys.argv[1]))
bad = []
if m.get("smoke_only"): bad.append("smoke run is not proof")
if m.get("debug_build"): bad.append("debug build: export release")
if not m.get("frames", {}).get("frame_count"): bad.append("no frames sampled")
if bad: sys.exit("CAPTURE FAIL: " + "; ".join(bad))
EOF
# A flat still (all black, all white) is a failed still, not a dark scene.
python3 - "$OUT" <<'EOF' || exit 1
import pathlib, sys
try:
    from PIL import Image
except ImportError:
    # A check that cannot run fails: install Pillow (pip install pillow).
    sys.exit("CAPTURE FAIL: Pillow is not installed, so the still check cannot run")
flat = []
for p in sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
    lo, hi = Image.open(p).convert("L").getextrema()
    if hi - lo < 16:
        flat.append(f"{p.name} (luma {lo}..{hi})")
if flat:
    sys.exit("CAPTURE FAIL: flat stills: " + ", ".join(flat))
EOF
python3 "$ROOT/tools/frame_stats.py" "$OUT/frame_times.csv" \
	--p99="${FRAME_P99_MS:-25}" --max="${FRAME_MAX_MS:-50}" > "$OUT/frames.txt" || { tail -1 "$OUT/frames.txt" >&2; exit 1; }
shots="$(find "$OUT" -name '*.png' | wc -l)"
gpu="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("adapter","?"))' "$OUT/metrics.json")"
echo "CAPTURE OK: gpu=$gpu $(tail -1 "$OUT/frames.txt" | sed 's/^FRAMES PASS //') shots=$shots"
