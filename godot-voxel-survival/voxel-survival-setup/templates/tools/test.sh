#!/usr/bin/env bash
# tools/test.sh - the one command every lane runs before every push.
# Exit 0 only when everything is green. Logs in build/test-logs/.
#
# Order: cheap and decisive first. Each CPU-heavy step runs under heavy.sh so
# it yields to a queued frame-time capture; headless Godot takes no GPU lock.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="$ROOT/tools/godot.sh"
HEAVY="$ROOT/tools/heavy.sh"
LOGS="$ROOT/build/test-logs"
mkdir -p "$LOGS"
status=0
fail() { echo "FAIL: $*" >&2; status=1; }

# --- Isolation: several worktrees run this at once on one machine. -----------
# Each run gets its own Godot user:// dir and TMPDIR, and a locked block of 256
# ports for any ENet/WebSocket test, so two runs never share saves or sockets.
RUN_DIR="$(mktemp -d "${TMPDIR:-/tmp}/test-run.XXXXXX")"
trap 'rm -rf "$RUN_DIR"' EXIT
export XDG_DATA_HOME="$RUN_DIR/data" TMPDIR="$RUN_DIR/tmp"
mkdir -p "$XDG_DATA_HOME" "$TMPDIR"
for block in $(seq 0 63); do
	exec 5>"/tmp/${PROJECT_SLUG:-game}-ports.$block.lock"
	if flock -n 5 2>/dev/null; then
		export TEST_PORT_BASE=$((20000 + block * 256))
		break
	fi
	exec 5>&-
done
echo "== isolation: port_base=${TEST_PORT_BASE:-none} user_data=$XDG_DATA_HOME"

# Keep headless tools away from your real credentials and keyring.
SAFE_ENV=(env -u GH_TOKEN -u GITHUB_TOKEN GIT_CONFIG_GLOBAL=/dev/null DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent/bus)

# --- Disk -------------------------------------------------------------------
avail_gib="$(df -BG --output=avail "$ROOT" 2>/dev/null | tail -n 1 | tr -dc '0-9')"
if [[ -n "$avail_gib" && "$avail_gib" -lt 40 ]]; then
	echo "WARNING: ${avail_gib} GiB free (< 40 GiB): delete old exports in build/" >&2
fi

# --- Rust -------------------------------------------------------------------
if [[ -f "$ROOT/rust/Cargo.toml" ]]; then
	echo "== cargo test"
	# Run from rust/ so cargo reads rust/.cargo/config.toml, the same flags as the
	# extension build; otherwise the two keep rebuilding each other's target.
	(cd "$ROOT/rust" && "$HEAVY" cargo test --workspace) > "$LOGS/cargo.log" 2>&1 || { tail -40 "$LOGS/cargo.log"; fail cargo; }
	echo "== build the gdext extension (debug) for the headless import and GUT"
	"$HEAVY" "$ROOT/tools/build_ext.sh" > "$LOGS/build_ext.log" 2>&1 || { tail -40 "$LOGS/build_ext.log"; fail build_ext; }
fi

# --- LFS --------------------------------------------------------------------
# A skip-smudge clone (or a rebase) leaves pointer files; Godot then imports a
# 130-byte text file as a model and fails far from the cause.
if grep -rlq "^version https://git-lfs.github.com/spec/v1" "$ROOT/game/assets" 2>/dev/null; then
	echo "== git lfs pull game/assets/**"
	(cd "$ROOT" && git lfs pull --include="game/assets/**") || fail lfs
fi

# --- Godot import -------------------------------------------------------------
echo "== godot headless import"
"${SAFE_ENV[@]}" "$HEAVY" "$GODOT" --headless --import > "$LOGS/import.log" 2>&1 || fail import
if grep -E "SCRIPT ERROR|^ERROR" "$LOGS/import.log"; then
	fail "import printed errors (see $LOGS/import.log)"
fi

# --- GUT --------------------------------------------------------------------
echo "== gut"
"${SAFE_ENV[@]}" "$GODOT" --headless -s res://addons/gut/gut_cmdln.gd \
	-gdir=res://test -ginclude_subdirs -gexit > "$LOGS/gut.log" 2>&1 || fail gut
grep -E "SCRIPT ERROR" "$LOGS/gut.log" && fail "gut printed script errors"
tail -6 "$LOGS/gut.log"

# --- Content lint and tool tests ----------------------------------------------
echo "== content lint"
if [[ -f "$ROOT/tools/lint_content.py" ]]; then
	python3 -B "$ROOT/tools/lint_content.py" > "$LOGS/lint.log" 2>&1 || { cat "$LOGS/lint.log"; fail lint; }
else
	fail "tools/lint_content.py is missing (copy the starter from the voxel-survival-setup skill)"
fi
for d in "$ROOT"/tools/*/tests; do
	[[ -d "$d" ]] || continue
	echo "== unit tests: ${d#"$ROOT"/}"
	python3 -B -m unittest discover -s "$d" -q > "$LOGS/$(basename "$(dirname "$d")")_tests.log" 2>&1 || fail "$d"
done

# --- Add your lane gates here -------------------------------------------------
# Every rule that cost a rework becomes a check here, with a seeded failure that
# proves the check can fail (see the skill's RULES.md, "Gates that can fail").

if [[ $status -eq 0 ]]; then
	echo "== ALL PASSED (free disk: ${avail_gib:-?} GiB)"
else
	echo "== FAILED (logs in $LOGS)"
fi
exit $status
