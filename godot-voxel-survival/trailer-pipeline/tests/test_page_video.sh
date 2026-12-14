#!/usr/bin/env bash
# Test for scripts/page_video.sh: encodes a full-range test clip with audio and
# checks both outputs exist, have the right codecs, TV-range yuv420p, faststart.
# Run: bash tests/test_page_video.sh   (needs ffmpeg with libvpx-vp9, libx264, libopus)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
ffmpeg -v error -f lavfi -i testsrc2=duration=3:size=1920x1080:rate=30 -f lavfi -i sine=frequency=440:duration=3 \
	-pix_fmt yuvj420p -c:v libx264 -c:a aac -shortest "$tmp/in.mp4"
bash "$HERE/../scripts/page_video.sh" "$tmp/in.mp4" "$tmp/out" 960 > "$tmp/log.txt"
fail() { echo "PAGE_VIDEO FAIL $*"; exit 1; }
[[ -s "$tmp/out.webm" && -s "$tmp/out.mp4" ]] || fail "missing outputs"
[[ "$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 "$tmp/out.webm")" == vp9 ]] || fail "webm is not vp9"
[[ "$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,pix_fmt -of csv=p=0 "$tmp/out.mp4")" == "h264,yuv420p" ]] || fail "mp4 is not h264 yuv420p"
[[ "$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$tmp/out.mp4")" == 1280 ]] || fail "not scaled to 1280"
[[ "$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$tmp/out.webm")" == opus ]] || fail "webm audio is not opus"
# faststart: the moov atom comes before mdat
python3 - "$tmp/out.mp4" <<'EOF' || fail "moov is not before mdat"
import sys
d = open(sys.argv[1], "rb").read()
assert d.find(b"moov") < d.find(b"mdat"), "moov after mdat"
EOF
grep -q '<source src="out.webm" type="video/webm">' "$tmp/log.txt" || fail "html snippet missing"
echo "PAGE_VIDEO PASS"
