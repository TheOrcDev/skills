#!/usr/bin/env bash
# contact_sheet.sh - one image of N evenly spaced frames from a capture, so the
# author (and the reviewer) look at every part of a clip before anyone else.
#
# Usage: contact_sheet.sh <video> [out.jpg] [cols=4] [rows=3] [width=480]
# Needs ffmpeg and ffprobe.
set -euo pipefail
if [[ $# -lt 1 ]]; then
	echo "usage: contact_sheet.sh <video> [out.jpg] [cols] [rows] [tile_width]" >&2
	exit 2
fi
in="$1"
out="${2:-${in%.*}-sheet.jpg}"
cols="${3:-4}"
rows="${4:-3}"
w="${5:-480}"
n=$((cols * rows))
dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$in")"
frames="$(ffprobe -v error -count_packets -select_streams v:0 -show_entries stream=nb_read_packets -of csv=p=0 "$in")"
if [[ -z "$frames" || "$frames" -lt "$n" ]]; then
	echo "contact_sheet: $in has ${frames:-0} frames, fewer than $n tiles" >&2
	exit 1
fi
step=$((frames / n))
# Every step-th frame, a timestamp burned in the corner, tiled.
ffmpeg -v error -y -i "$in" -vf "select='not(mod(n\,$step))',scale=$w:-2,drawtext=text='%{pts\:hms}':x=6:y=6:fontsize=18:fontcolor=white:box=1:boxcolor=black@0.5,tile=${cols}x${rows}" \
	-frames:v 1 -q:v 3 "$out" 2>/dev/null \
	|| ffmpeg -v error -y -i "$in" -vf "select='not(mod(n\,$step))',scale=$w:-2,tile=${cols}x${rows}" -frames:v 1 -q:v 3 "$out"
echo "contact_sheet: $out ($n tiles over ${dur}s)"
