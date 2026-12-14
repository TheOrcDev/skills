class_name HostGuard
extends RefCounted
## Host-side refusals for a host-authoritative co-op game. Every check returns
## "" when the request may go ahead, or a stable reason string the session
## sends back to the owner and counts for tests.
##
## Order inside every check: finite first (NaN passes every comparison), then
## world bounds, then reach. Identity comes only from the transport sender id.

const WORLD_HALF_XZ_M := 4096.0
const WORLD_MIN_Y_M := -64.0
const WORLD_MAX_Y_M := 192.0
const DIG_REACH_M := 8.5            # distance from the player to the far edge of the brush
const MAX_DIG_RADIUS_M := 3.0
const PLACE_REACH_M := 10.0
const BUCKET_IDLE_PRUNE_S := 60.0

## action -> [tokens per second, burst]
const RATE_LIMITS := {
	"dig": [4.0, 4.0],
	"place": [2.0, 2.0],
	"deposit": [10.0, 10.0],
	"move": [30.0, 30.0],
	"combat": [6.0, 6.0],
}

var refusals := {}                  # reason -> count, asserted by tests
var _peer_to_player := {}           # transport peer id -> stable player id (after join only)
var _buckets := {}                  # player id -> {action -> [tokens, last_t]}; kept across reconnects


# --- identity ----------------------------------------------------------------

func register_joined(peer_id: int, player_id: int) -> void:
	_peer_to_player[peer_id] = player_id


func unregister_peer(peer_id: int) -> void:
	_peer_to_player.erase(peer_id)  # buckets stay: reconnecting must not refill them


## The player behind an RPC, or 0 when the peer has not joined.
func resolve_sender(sender_peer_id: int) -> int:
	return _peer_to_player.get(sender_peer_id, 0)


## A payload that names a player must name the sender.
func check_claimed_player(sender_peer_id: int, claimed_player_id: int) -> String:
	var pid := resolve_sender(sender_peer_id)
	if pid == 0:
		return _refuse("not_joined")
	if claimed_player_id != pid:
		return _refuse("forged_sender")
	return ""


# --- rate --------------------------------------------------------------------

func consume_rate(player_id: int, action: String, now_s: float) -> bool:
	if not is_finite(now_s):
		_refuse("non_finite")
		return false
	var spec: Array = RATE_LIMITS.get(action, [1.0, 1.0])
	var per_player: Dictionary = _buckets.get_or_add(player_id, {})
	var b: Array = per_player.get(action, [spec[1], now_s])
	var tokens: float = minf(spec[1], b[0] + maxf(0.0, now_s - b[1]) * spec[0])
	if tokens < 1.0:
		per_player[action] = [tokens, now_s]
		_refuse("rate_" + action)
		return false
	per_player[action] = [tokens - 1.0, now_s]
	return true


func prune_stale_buckets(now_s: float) -> void:
	for pid in _buckets.keys():
		var newest := 0.0
		for b in _buckets[pid].values():
			newest = maxf(newest, b[1])
		if now_s - newest > BUCKET_IDLE_PRUNE_S and not _peer_to_player.values().has(pid):
			_buckets.erase(pid)


# --- geometry ----------------------------------------------------------------

func check_world_bounds(p: Vector3) -> String:
	if not p.is_finite():
		return _refuse("non_finite")
	if absf(p.x) > WORLD_HALF_XZ_M or absf(p.z) > WORLD_HALF_XZ_M or p.y < WORLD_MIN_Y_M or p.y > WORLD_MAX_Y_M:
		return _refuse("out_of_world")
	return ""


func check_dig(player_pos: Vector3, target: Vector3, radius_m: float) -> String:
	if not player_pos.is_finite() or not target.is_finite() or not is_finite(radius_m):
		return _refuse("non_finite")
	for p in [player_pos, target]:
		var r := check_world_bounds(p)
		if r != "":
			return r
	if radius_m <= 0.0 or radius_m > MAX_DIG_RADIUS_M:
		return _refuse("bad_radius")
	# The brush reaches radius past its centre: judge its far edge, not its centre.
	if player_pos.distance_to(target) + radius_m > DIG_REACH_M:
		return _refuse("out_of_reach_dig")
	return ""


## Is a world point inside a footprint rotated by rot_y about its centre?
## Uses the engine's own basis so the convention matches Node3D.rotation.y.
func point_in_footprint(point: Vector3, centre: Vector3, rot_y: float, half_extents: Vector3) -> bool:
	if not point.is_finite() or not centre.is_finite() or not is_finite(rot_y):
		return false
	var local := Basis(Vector3.UP, rot_y).inverse() * (point - centre)
	return absf(local.x) <= half_extents.x and absf(local.y) <= half_extents.y and absf(local.z) <= half_extents.z


# --- strings -----------------------------------------------------------------

func check_string(s: String, max_len: int) -> String:
	if s.length() > max_len:
		return _refuse("oversize_arg")
	return ""


func _refuse(reason: String) -> String:
	refusals[reason] = refusals.get(reason, 0) + 1
	return reason
