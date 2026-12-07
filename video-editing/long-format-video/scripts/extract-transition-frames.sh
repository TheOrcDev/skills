#!/usr/bin/env bash
# Extract a small contact strip around each transition time so you can check
# that a visual does not drop out, a word is not clipped, and no frame goes
# black or empty.
#
# Usage:
#   extract-transition-frames.sh <video> <out-dir> <time> [time...]
#
# Each <time> is seconds (12.4) or mm:ss / hh:mm:ss. For every time, five
# frames are written: two before, the frame on the cut, two after.
# Also writes a contact sheet per time as contact-<tag>.png.

set -euo pipefail

if [[ $# -lt 3 ]]; then
  echo "Usage: $0 <video> <out-dir> <time> [time...]" >&2
  exit 2
fi

video=$1
out=$2
shift 2

if [[ ! -f $video ]]; then
  echo "missing video: $video" >&2
  exit 1
fi
mkdir -p "$out"

fps=$(ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of default=nw=1:nk=1 "$video")
if [[ -z $fps || $fps == N/A || $fps == 0/0 ]]; then
  fps=30
fi
# avg_frame_rate may be 30/1
fps_val=$(python3 -c "s='$fps'; print(float(s.split('/')[0])/float(s.split('/')[1]) if '/' in s else float(s))")
step=$(python3 -c "print(1.0 / $fps_val)")

to_seconds() {
  python3 -c "
s='$1'
parts=s.split(':')
if len(parts)==1:
    print(float(parts[0]))
elif len(parts)==2:
    print(int(parts[0])*60 + float(parts[1]))
else:
    print(int(parts[0])*3600 + int(parts[1])*60 + float(parts[2]))
"
}

i=0
for t in "$@"; do
  i=$((i + 1))
  mid=$(to_seconds "$t")
  tag=$(python3 -c "print(f'{$mid:.3f}s'.replace('.','p'))")
  dir="$out/$tag"
  mkdir -p "$dir"
  files=()
  for off in -2 -1 0 1 2; do
    ts=$(python3 -c "print(max(0.0, $mid + $off * $step))")
    frame=$(printf '%s/f%+d.png' "$dir" "$off")
    ffmpeg -hide_banner -loglevel error -y -ss "$ts" -i "$video" -frames:v 1 "$frame"
    files+=("$frame")
  done
  # Contact sheet, left to right: -2, -1, cut, +1, +2
  ffmpeg -hide_banner -loglevel error -y \
    -i "${files[0]}" -i "${files[1]}" -i "${files[2]}" -i "${files[3]}" -i "${files[4]}" \
    -filter_complex "[0][1][2][3][4]hstack=inputs=5,scale=iw/2:ih/2" \
    "$out/contact-$tag.png"
  echo "wrote $out/contact-$tag.png"
done
