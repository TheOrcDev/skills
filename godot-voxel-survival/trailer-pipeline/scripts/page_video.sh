#!/usr/bin/env bash
# page_video.sh - encode one video twice for a review page, so it plays in
# every viewer: VP9 WebM (list it first) and H.264 yuv420p MP4 with faststart
# (list it second). One viewer could not play VP9; another showed H.264 blank.
#
# Usage: page_video.sh <input> <out-prefix> [total-kbps=960] [max-width=1280]
#   writes <out-prefix>.webm and <out-prefix>.mp4, two-pass, audio as Opus / AAC.
# The bitrate is split about 45/55 between VP9 and H.264. For a single-file
# page with base64 media, keep both together near 6 MB raw: for 50 s that is
# about 960 kbps total.
# Engine captures (Godot Movie Maker) are full-range yuvj420p: converted to
# TV range here, so colours do not shift.
set -euo pipefail
if [[ $# -lt 2 ]]; then
	echo "usage: page_video.sh <input> <out-prefix> [total-kbps] [max-width]" >&2
	exit 2
fi
in="$1"; out="$2"; total="${3:-960}"; total="${total%k}"; maxw="${4:-1280}"
vp9=$(( total * 45 / 100 - 48 )); h264=$(( total * 55 / 100 - 64 ))
(( vp9 > 50 && h264 > 50 )) || { echo "page_video: total bitrate too low" >&2; exit 2; }
vf="scale='min($maxw,iw)':-2:in_range=auto:out_range=tv,format=yuv420p"
has_audio="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$in" | head -1)"
log="$(mktemp -d)"; trap 'rm -rf "$log"' EXIT

a_webm=(-an); a_mp4=(-an)
[[ -n "$has_audio" ]] && a_webm=(-c:a libopus -b:a 48k) && a_mp4=(-c:a aac -b:a 64k)

ffmpeg -v error -y -i "$in" -vf "$vf" -c:v libvpx-vp9 -b:v "${vp9}k" -row-mt 1 -pass 1 -passlogfile "$log/vp9" -an -f webm /dev/null
ffmpeg -v error -y -i "$in" -vf "$vf" -c:v libvpx-vp9 -b:v "${vp9}k" -row-mt 1 -pass 2 -passlogfile "$log/vp9" "${a_webm[@]}" "$out.webm"
ffmpeg -v error -y -i "$in" -vf "$vf" -c:v libx264 -b:v "${h264}k" -preset slow -pass 1 -passlogfile "$log/x264" -an -f mp4 /dev/null
ffmpeg -v error -y -i "$in" -vf "$vf" -c:v libx264 -b:v "${h264}k" -preset slow -pass 2 -passlogfile "$log/x264" \
	-profile:v high -pix_fmt yuv420p -movflags +faststart "${a_mp4[@]}" "$out.mp4"

for f in "$out.webm" "$out.mp4"; do
	codec="$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,pix_fmt -of csv=p=0 "$f")"
	echo "page_video: $f $(du -k "$f" | cut -f1) KB ($codec)"
done
echo '<video controls playsinline preload="metadata">'
echo "  <source src=\"$(basename "$out").webm\" type=\"video/webm\">"
echo "  <source src=\"$(basename "$out").mp4\" type=\"video/mp4\">"
echo '</video>'
