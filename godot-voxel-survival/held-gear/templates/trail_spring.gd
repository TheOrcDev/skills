class_name TrailSpring
extends RefCounted
## Rule 41: carried gear lags and swings with the gait, bounded, never rigid.
## A client-only, fixed-step damped spring driven by the CHEST's acceleration
## (never by the hand it moves, which would feed back through IK).
##
## Use: every frame, give it the chest marker's acceleration expressed in chest
## space; it returns an offset Transform3D to compose with the item's fitted
## rest transform, once, before hand IK:  item = chest * fitted_rest * offset
##
## Defaults are Long Thaw's short-tool values. Set travel_max_m and
## pitch_max_rad per tool from slices of the item against the posed body.

const STEP_S := 1.0 / 240.0      # same feel at 30 and 144 fps
const MAX_STEPS := 16            # a long hitch does not spin the loop
const HITCH_S := 0.1             # longer than this: reset, do not integrate
const TELEPORT_M := 1.0

var freq_hz := 3.6               # translation spring
var damping := 0.65
var axis_weight := Vector3(0.35, 0.65, 1.0)
var pitch_freq_hz := 2.6
var pitch_damping := 0.65
var pitch_per_accel := 0.004     # rad of pitch per m/s^2 of forward acceleration
var travel_max_m := 0.024
var pitch_max_rad := deg_to_rad(1.9)
var input_tau_s := 0.05          # low-pass on the input acceleration

var _acc := 0.0
var _a_filt := Vector3.ZERO
var _x := Vector3.ZERO
var _v := Vector3.ZERO
var _p := 0.0
var _pv := 0.0


func reset() -> void:
	_acc = 0.0
	_a_filt = Vector3.ZERO
	_x = Vector3.ZERO
	_v = Vector3.ZERO
	_p = 0.0
	_pv = 0.0


## chest_accel: chest-frame acceleration (m/s^2). moved_m: how far the chest
## jumped this frame (a teleport resets). Returns the offset to apply.
func update(chest_accel: Vector3, delta: float, moved_m := 0.0) -> Transform3D:
	if not chest_accel.is_finite() or not is_finite(delta) or delta <= 0.0:
		return offset()
	if delta > HITCH_S or moved_m > TELEPORT_M:
		reset()
		return offset()
	_acc += delta
	var steps := 0
	while _acc >= STEP_S and steps < MAX_STEPS:
		_step(chest_accel, STEP_S)
		_acc -= STEP_S
		steps += 1
	if steps == MAX_STEPS:
		_acc = 0.0
	return offset()


func offset() -> Transform3D:
	var t := Vector3(_soft(_x.x, travel_max_m), _soft(_x.y, travel_max_m), _soft(_x.z, travel_max_m))
	var pitch := _soft(_p, pitch_max_rad)
	return Transform3D(Basis(Vector3.RIGHT, pitch), t)


func _step(a_in: Vector3, h: float) -> void:
	_a_filt += (a_in - _a_filt) * (h / (input_tau_s + h))
	# The load lags: its target displacement opposes the acceleration.
	var w := TAU * freq_hz
	var target := -_a_filt * axis_weight / (w * w)
	var acc := (target - _x) * w * w - _v * 2.0 * damping * w
	_v += acc * h                      # semi-implicit Euler: stable for h^2 + 4*zeta*h*w < 4
	_x += _v * h
	var pw := TAU * pitch_freq_hz
	var p_target := -_a_filt.z * pitch_per_accel
	var pacc := (p_target - _p) * pw * pw - _pv * 2.0 * pitch_damping * pw
	_pv += pacc * h
	_p += _pv * h


## Soft saturation into the limit, then a hard clamp.
func _soft(v: float, limit: float) -> float:
	if limit <= 0.0:
		return 0.0
	return clampf(limit * tanh(v / limit), -limit, limit)
