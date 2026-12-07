#!/usr/bin/env python3
"""Map and optionally tighten awkward pauses in a talking-head take.

Finds gaps between speech, walks each edge so soft consonants are not clipped,
and can apply hard cuts that leave a short natural beat.

This is a map, not a finished edit. Listen to every proposed cut. Keep natural
breaths. Never clip words. Do not run --apply on a screen-share if the picture
changes across the pause (a cut there makes the page jump).

Examples:
  python3 tighten-pauses.py take.mp4
  python3 tighten-pauses.py take.mp4 --json pauses.json
  python3 tighten-pauses.py take.mp4 --apply tightened.mp4
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

SAMPLE_RATE = 16000
DETECT_DB = -42.0
EDGE_DB = -48.0
# Mid-length pauses were left behind when the floor was 0.33 s. Start lower,
# then listen and go further if a beat still feels slow.
DEFAULT_MIN_PAUSE = 0.28
DEFAULT_LEAVE = 0.20
# Leave a little more after a word than before the next one, matching the
# join rule used on Longs: about 0.10-0.13 s after, 0.08-0.11 s before.
LEAVE_AFTER_FRAC = 0.55
FADE_FRAMES = 2


def run(cmd: list[str], **kwargs) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, check=True, **kwargs)


def probe_duration(path: Path) -> float:
    out = run(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=nw=1:nk=1",
            str(path),
        ],
        capture_output=True,
        text=True,
    ).stdout.strip()
    if not out or out == "N/A":
        raise SystemExit(f"could not read duration: {path}")
    return float(out)


def probe_fps(path: Path) -> float:
    out = run(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=avg_frame_rate",
            "-of",
            "default=nw=1:nk=1",
            str(path),
        ],
        capture_output=True,
        text=True,
    ).stdout.strip()
    if not out or out in {"N/A", "0/0"}:
        return 30.0
    if "/" in out:
        num, den = out.split("/", 1)
        den_f = float(den)
        return float(num) / den_f if den_f else 30.0
    return float(out)


def has_video(path: Path) -> bool:
    out = run(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=codec_type",
            "-of",
            "default=nw=1:nk=1",
            str(path),
        ],
        capture_output=True,
        text=True,
    ).stdout.strip()
    return out == "video"


def load_mono16(path: Path, work: Path) -> tuple[list[int], float]:
    wav = work / "mono16.wav"
    run(
        [
            "ffmpeg",
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            "-i",
            str(path),
            "-ac",
            "1",
            "-ar",
            str(SAMPLE_RATE),
            "-f",
            "s16le",
            str(wav),
        ]
    )
    data = wav.read_bytes()
    samples = list(struct.unpack("<" + "h" * (len(data) // 2), data))
    return samples, len(samples) / SAMPLE_RATE


def rms_db(samples: list[int], start: int, end: int) -> float:
    seg = samples[max(0, start) : min(len(samples), end)]
    if not seg:
        return -120.0
    mean = sum(v * v for v in seg) / len(seg)
    return 20.0 * math.log10((mean ** 0.5) / 32768.0 + 1e-12)


def speech_mask(samples: list[int], detect_db: float, window: int = 320) -> list[bool]:
    """20 ms windows. A window is speech if RMS is above detect_db."""
    mask = []
    for i in range(0, len(samples), window):
        mask.append(rms_db(samples, i, i + window) > detect_db)
    return mask


def islands_from_mask(mask: list[bool], window: int) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    i = 0
    while i < len(mask):
        if not mask[i]:
            i += 1
            continue
        j = i
        while j < len(mask) and mask[j]:
            j += 1
        start = i * window / SAMPLE_RATE
        end = min(len(mask), j) * window / SAMPLE_RATE
        if end - start >= 0.04:
            out.append((start, end))
        i = j
    return out


def walk_edges(
    samples: list[int], start: float, end: float, duration: float
) -> tuple[float, float]:
    """Expand a speech island through samples louder than EDGE_DB so a soft
    onset or tail (s, h, f) still counts as part of the word."""
    lo = max(0, int(start * SAMPLE_RATE))
    hi = min(len(samples), int(end * SAMPLE_RATE))
    step = 80  # 5 ms
    while lo > 0 and rms_db(samples, lo - step, lo) > EDGE_DB:
        lo -= step
    while hi < len(samples) and rms_db(samples, hi, hi + step) > EDGE_DB:
        hi += step
    return max(0.0, lo / SAMPLE_RATE), min(duration, hi / SAMPLE_RATE)


def merge_islands(islands: list[tuple[float, float]], gap: float) -> list[tuple[float, float]]:
    if not islands:
        return []
    merged = [islands[0]]
    for a, b in islands[1:]:
        pa, pb = merged[-1]
        if a - pb <= gap:
            merged[-1] = (pa, max(pb, b))
        else:
            merged.append((a, b))
    return merged


def plan_keeps(
    islands: list[tuple[float, float]],
    duration: float,
    min_pause: float,
    leave: float,
) -> tuple[list[dict], list[tuple[float, float]]]:
    if not islands:
        return [], []

    # Pad the first word start and last word end so we do not leave a long
    # dead head or tail, but still keep a short natural beat.
    head_pad = min(leave * (1.0 - LEAVE_AFTER_FRAC), islands[0][0])
    tail_pad = min(leave * LEAVE_AFTER_FRAC, max(0.0, duration - islands[-1][1]))
    keeps = [(islands[0][0] - head_pad, islands[0][1])]
    pauses: list[dict] = []

    if islands[0][0] > 0.02:
        pauses.append(
            {
                "kind": "head",
                "start": 0.0,
                "end": islands[0][0],
                "old": round(islands[0][0], 3),
                "kept": False,
                "reason": "dead air before first word",
            }
        )

    for prev, nxt in zip(islands, islands[1:]):
        gap = nxt[0] - prev[1]
        if gap < min_pause:
            # Keep the whole gap (natural breath or already-tight beat).
            keeps[-1] = (keeps[-1][0], nxt[1])
            pauses.append(
                {
                    "kind": "inside",
                    "start": round(prev[1], 3),
                    "end": round(nxt[0], 3),
                    "old": round(gap, 3),
                    "new": round(gap, 3),
                    "kept": True,
                    "reason": "shorter than min-pause; left as a natural beat",
                }
            )
            continue
        after = leave * LEAVE_AFTER_FRAC
        before = leave * (1.0 - LEAVE_AFTER_FRAC)
        cut_from = prev[1] + after
        cut_to = nxt[0] - before
        if cut_to <= cut_from:
            keeps[-1] = (keeps[-1][0], nxt[1])
            pauses.append(
                {
                    "kind": "inside",
                    "start": round(prev[1], 3),
                    "end": round(nxt[0], 3),
                    "old": round(gap, 3),
                    "new": round(gap, 3),
                    "kept": True,
                    "reason": "leave budget would overlap; left unchanged",
                }
            )
            continue
        new_gap = after + before
        keeps[-1] = (keeps[-1][0], cut_from)
        keeps.append((cut_to, nxt[1]))
        pauses.append(
            {
                "kind": "inside",
                "start": round(prev[1], 3),
                "end": round(nxt[0], 3),
                "old": round(gap, 3),
                "new": round(new_gap, 3),
                "cut": [round(cut_from, 3), round(cut_to, 3)],
                "kept": False,
                "reason": "tighten to a short natural beat",
            }
        )

    keeps[-1] = (keeps[-1][0], islands[-1][1] + tail_pad)
    if duration - islands[-1][1] > 0.02:
        pauses.append(
            {
                "kind": "tail",
                "start": round(islands[-1][1], 3),
                "end": round(duration, 3),
                "old": round(duration - islands[-1][1], 3),
                "kept": False,
                "reason": "dead air after last word",
            }
        )
    keeps = [(round(a, 3), round(min(duration, b), 3)) for a, b in keeps if b - a > 0.01]
    return pauses, keeps


def print_plan(pauses: list[dict], keeps: list[tuple[float, float]], duration: float) -> None:
    old = duration
    new = sum(b - a for a, b in keeps)
    print(f"source duration: {old:.3f}s")
    print(f"tightened duration: {new:.3f}s  ({old - new:.3f}s removed)")
    print(f"keep ranges ({len(keeps)}):")
    for a, b in keeps:
        print(f"  {a:8.3f} -> {b:8.3f}   ({b - a:.3f}s)")
    cuttable = [p for p in pauses if not p.get("kept") and p["kind"] == "inside"]
    print(f"pauses tightened: {len(cuttable)}")
    for p in pauses:
        if p["kind"] != "inside":
            print(f"  {p['kind']:6} {p['old']:.3f}s  {p['reason']}")
            continue
        flag = "KEEP" if p.get("kept") else "CUT "
        new = p.get("new", p["old"])
        print(f"  {flag}  {p['start']:8.3f}-{p['end']:8.3f}  {p['old']:.3f}s -> {new:.3f}s  {p['reason']}")


def apply_keep_ranges(
    src: Path,
    dest: Path,
    keeps: list[tuple[float, float]],
    fps: float,
    video: bool,
) -> None:
    if not keeps:
        raise SystemExit("no keep ranges to apply")
    fade = FADE_FRAMES / fps if fps else 0.067
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        parts = []
        for i, (a, b) in enumerate(keeps):
            part = td_path / f"part-{i:03d}.mp4"
            dur = b - a
            fade_out_start = max(0.0, dur - fade)
            af = (
                f"afade=t=in:st=0:d={fade:.4f},"
                f"afade=t=out:st={fade_out_start:.4f}:d={fade:.4f}"
            )
            cmd = [
                "ffmpeg",
                "-hide_banner",
                "-loglevel",
                "error",
                "-y",
                "-ss",
                f"{a:.3f}",
                "-i",
                str(src),
                "-t",
                f"{dur:.3f}",
            ]
            if video:
                cmd += [
                    "-vf",
                    "setsar=1",
                    "-c:v",
                    "libx264",
                    "-preset",
                    "fast",
                    "-crf",
                    "18",
                    "-pix_fmt",
                    "yuv420p",
                ]
            else:
                cmd += ["-vn"]
            cmd += ["-af", af, "-c:a", "aac", "-ar", "48000", "-ac", "2", str(part)]
            run(cmd)
            parts.append(part)
        lst = td_path / "list.txt"
        lst.write_text("".join(f"file '{p}'\n" for p in parts))
        run(
            [
                "ffmpeg",
                "-hide_banner",
                "-loglevel",
                "error",
                "-y",
                "-f",
                "concat",
                "-safe",
                "0",
                "-i",
                str(lst),
                "-c",
                "copy",
                "-movflags",
                "+faststart",
                str(dest),
            ]
        )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="source video or audio")
    parser.add_argument("--json", type=Path, help="write the plan as JSON")
    parser.add_argument("--apply", type=Path, help="write a tightened review file")
    parser.add_argument(
        "--min-pause",
        type=float,
        default=DEFAULT_MIN_PAUSE,
        help=f"only tighten gaps this long or longer (default {DEFAULT_MIN_PAUSE})",
    )
    parser.add_argument(
        "--leave",
        type=float,
        default=DEFAULT_LEAVE,
        help=f"heard gap to leave after a cut, seconds (default {DEFAULT_LEAVE})",
    )
    parser.add_argument(
        "--detect-db",
        type=float,
        default=DETECT_DB,
        help=f"RMS speech floor in dBFS (default {DETECT_DB})",
    )
    args = parser.parse_args(argv)

    src = args.input.expanduser().resolve()
    if not src.exists():
        raise SystemExit(f"missing file: {src}")
    if args.min_pause <= 0 or args.leave <= 0:
        raise SystemExit("--min-pause and --leave must be positive")

    detect_db = args.detect_db

    duration = probe_duration(src)
    fps = probe_fps(src) if has_video(src) else 30.0
    video = has_video(src)

    with tempfile.TemporaryDirectory() as td:
        samples, wav_dur = load_mono16(src, Path(td))
    duration = min(duration, wav_dur)
    mask = speech_mask(samples, detect_db)
    raw = islands_from_mask(mask, 320)
    walked = [walk_edges(samples, a, b, duration) for a, b in raw]
    # Merge islands that only have a tiny sliver between them after walking.
    islands = merge_islands(walked, gap=0.04)
    pauses, keeps = plan_keeps(islands, duration, args.min_pause, args.leave)
    print_plan(pauses, keeps, duration)

    payload = {
        "input": str(src),
        "duration": round(duration, 3),
        "fps": round(fps, 3),
        "min_pause": args.min_pause,
        "leave": args.leave,
        "detect_db": detect_db,
        "edge_db": EDGE_DB,
        "islands": [{"start": round(a, 3), "end": round(b, 3)} for a, b in islands],
        "pauses": pauses,
        "keeps": [{"start": a, "end": b} for a, b in keeps],
        "note": (
            "Listen before you keep this cut. Do not apply blindly to screen-share "
            "if the page changes across a pause. Retiming overlays is required after "
            "any EDL change."
        ),
    }
    if args.json:
        args.json.expanduser().resolve().write_text(json.dumps(payload, indent=2) + "\n")
        print(f"wrote {args.json}")
    if args.apply:
        dest = args.apply.expanduser().resolve()
        dest.parent.mkdir(parents=True, exist_ok=True)
        apply_keep_ranges(src, dest, keeps, fps, video)
        print(f"wrote {dest}")
        print("This file is a review cut. The Long itself is recut in the EDL, then rendered.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
