#!/usr/bin/env bash
# tools/export.sh - export one preset in a fixed order so a cold worktree never
# packs a stale or missing native library:
#   1. build the gdext extension (debug for the import, release for the export)
#   2. headless import
#   3. headless --export-release
# Godot prints import, script and shader errors and still exits 0, so every
# log is grepped. The output must be inside build/<subdir>/: an earlier version
# deleted the parent of any output path it was given, which could have been
# /tmp with every lane's locks in it.
#
# Usage: tools/export.sh "<preset name>" build/export/<subdir>/<file>
#   e.g. tools/export.sh "Linux client" build/export/client/game.x86_64
#        tools/export.sh "Linux server" build/export/server/game-server.x86_64
# Prints EXPORT OK: <path>
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# -ne 2 ]]; then
	echo "usage: tools/export.sh \"<preset>\" build/export/<subdir>/<file>" >&2
	exit 2
fi
PRESET="$1"
OUT="$(realpath -m "$2")"
case "$OUT" in
	"$ROOT"/build/*/*) ;;
	*) echo "export: refusing output outside build/<subdir>/: $OUT" >&2; exit 2 ;;
esac
OUT_DIR="$(dirname "$OUT")"
LOGS="$ROOT/build/export-logs"
mkdir -p "$LOGS"

avail="$(df -BG --output=avail "$ROOT" 2>/dev/null | tail -1 | tr -dc 0-9)"
[[ -n "$avail" && "$avail" -lt 40 ]] && echo "WARNING: ${avail} GiB free (< 40): delete old exports" >&2

# A skip-smudge clone or a rebase leaves LFS pointer files; never pack one.
if grep -rlq "^version https://git-lfs.github.com/spec/v1" "$ROOT/game" 2>/dev/null; then
	(cd "$ROOT" && git lfs pull --include="game/**")
	if grep -rlq "^version https://git-lfs.github.com/spec/v1" "$ROOT/game" 2>/dev/null; then
		echo "export: LFS pointer files remain under game/" >&2; exit 1
	fi
fi

if [[ -x "$ROOT/tools/build_ext.sh" ]]; then
	"$ROOT/tools/heavy.sh" "$ROOT/tools/build_ext.sh" --both
fi

check_log() {
	if grep -E '^(SCRIPT |SHADER )?ERROR' "$1"; then
		echo "export: errors in $1" >&2; exit 1
	fi
}
"$ROOT/tools/heavy.sh" "$ROOT/tools/godot.sh" --headless --import > "$LOGS/import.log" 2>&1 || { tail -30 "$LOGS/import.log"; exit 1; }
check_log "$LOGS/import.log"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"
"$ROOT/tools/heavy.sh" "$ROOT/tools/godot.sh" --headless --export-release "$PRESET" "$OUT" > "$LOGS/export.log" 2>&1 \
	|| { tail -30 "$LOGS/export.log"; exit 1; }
check_log "$LOGS/export.log"
[[ -s "$OUT" ]] || { echo "export: nothing written at $OUT" >&2; exit 1; }
echo "EXPORT OK: $OUT"
