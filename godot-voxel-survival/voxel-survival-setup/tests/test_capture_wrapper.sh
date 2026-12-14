#!/usr/bin/env bash
# Tests templates/tools/capture.sh with a stub "exported client" (no GPU needed):
#   1. movie mode writes override.cfg beside the binary with the requested
#      viewport, does not pass --resolution, removes override.cfg afterwards,
#      encodes an MP4 and a contact sheet;
#   2. client mode passes on good metrics and a real still;
#   3. client mode fails on a flat still, on a debug build, on zero frames;
#   4. client mode fails closed when Pillow is missing.
# Run: bash tests/test_capture_wrapper.sh   (Linux; needs flock, ffmpeg, python3; uses uv for Pillow)
set -euo pipefail
SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/tools" "$T/build/export/client"
cp "$SKILL"/scripts/* "$SKILL"/templates/tools/* "$T/tools/"
export GPU_LOCK_PATH="$T/gpu.lock" CLIENT_BIN="$T/build/export/client/game.x86_64"
unset GPU_LOCK_HELD GPU_RENDER_HELD HEAVY_LOCK_HELD

# The stub client: behaves like the QA runner; STUB_MODE picks what it writes.
cat > "$CLIENT_BIN" <<'EOF'
#!/usr/bin/env bash
out=""; movie=""
for a in "$@"; do
  case "$a" in --qa-out=*) out="${a#*=}" ;; --resolution) echo "STUB saw --resolution" ;; esac
done
prev=""; for a in "$@"; do [[ "$prev" == --write-movie ]] && movie="$a"; prev="$a"; done
here="$(dirname "$0")"
if [[ -n "$movie" ]]; then
  [[ -f "$here/override.cfg" ]] && cat "$here/override.cfg" > "$out/override_seen.txt"
  ffmpeg -v error -f lavfi -i testsrc2=duration=1:size=320x180:rate=30 -c:v mjpeg "$movie"
  echo "QA RESULT PASS"; exit 0
fi
python3 - "$out" "${STUB_MODE:-good}" <<'PY'
import json, sys, struct, zlib, pathlib
out, mode = pathlib.Path(sys.argv[1]), sys.argv[2]
n = 0 if mode == "noframes" else 200
(out / "frame_times.csv").write_text("frame_ms\n" + "16.6\n" * n)
m = {"adapter": "Stub GPU", "debug_build": mode == "debug", "smoke_only": False,
     "frames": {"frame_count": n}, "checks": []}
(out / "metrics.json").write_text(json.dumps(m))
w = h = 8   # a tiny greyscale PNG: a gradient, or flat grey
rows = b"".join(b"\x00" + bytes((128 if mode == "flat" else (x * 30) % 256) for x in range(w)) for _ in range(h))
def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b"")
(out / "shot.png").write_bytes(png)
PY
echo "QA RESULT PASS"
EOF
chmod +x "$CLIENT_BIN"

fails=0
check() { if "$@"; then :; else echo "CAPTURE_WRAPPER FAIL: $*"; fails=$((fails + 1)); fi; }
with_pillow() { uv run -q --no-project --with pillow "$@"; }

# 1. movie mode
out="$(bash "$T/tools/capture.sh" smoke --skip-export --mode=movie --res=1920x1080 2>&1)" || { echo "$out"; fails=$((fails + 1)); }
check grep -q '^MOVIE OK' <<< "$out"
check grep -q 'viewport_width=1920' "$T/build/capture/smoke-movie/override_seen.txt"
check grep -q 'viewport_height=1080' "$T/build/capture/smoke-movie/override_seen.txt"
check test ! -e "$T/build/export/client/override.cfg"
check test -s "$T/build/capture/smoke-movie/movie.mp4"
check test -s "$T/build/capture/smoke-movie/sheet.jpg"
check bash -c "! grep -q 'STUB saw --resolution' '$T/build/capture/smoke-movie/log.txt'"

# 2. client mode, good
out="$(STUB_MODE=good with_pillow bash "$T/tools/capture.sh" smoke --skip-export 2>&1)" || { echo "$out"; fails=$((fails + 1)); }
check grep -q '^CAPTURE OK: gpu=Stub GPU' <<< "$out"

# 3. client mode, bad runs must fail
for mode in flat debug noframes; do
  if STUB_MODE=$mode with_pillow bash "$T/tools/capture.sh" smoke --skip-export > "$T/$mode.txt" 2>&1; then
    echo "CAPTURE_WRAPPER FAIL: $mode run passed"; fails=$((fails + 1))
  fi
done
check grep -q 'flat stills' "$T/flat.txt"
check grep -q 'debug build' "$T/debug.txt"
check grep -q 'no frames sampled' "$T/noframes.txt"

# 4. no Pillow: fail closed (run with a Python that has no PIL)
if python3 -c 'import PIL' 2>/dev/null; then
  echo "CAPTURE_WRAPPER SKIP no-Pillow case (system python3 has Pillow)"
elif STUB_MODE=good bash "$T/tools/capture.sh" smoke --skip-export > "$T/nopil.txt" 2>&1; then
  echo "CAPTURE_WRAPPER FAIL: passed without Pillow"; fails=$((fails + 1))
else
  check grep -q 'Pillow is not installed' "$T/nopil.txt"
fi

if [[ $fails -eq 0 ]]; then echo "CAPTURE_WRAPPER PASS"; else echo "CAPTURE_WRAPPER FAIL ($fails)"; exit 1; fi
