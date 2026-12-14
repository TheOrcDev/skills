class_name TrailSpring
extends RefCounted
## Rule 41: a tool trailed in the hand (or carried on a settled hold) lags and
## swings with the gait, bounded, never rigid. Client-only and cosmetic.
##
## Drive: the frame of an IMMUTABLE marker on the chest at the item's rest grip
## point (never the item or the hand IK then moves: that feeds back). Its
## linear acceleration moves the item; its angular acceleration about the
## chest's X axis pitches the item about the GRIP, not the item's origin.
##
## Per frame:   var off := trail.update(chest_marker.global_transform, delta)
##              item.transform = item_fitted_rest * off      (once, before hand IK)
##
## Conventions: Godot's, so -Z is forward. Forward acceleration (-Z) gives a
## lag toward +Z (behind): 5 m/s^2 gives about 9.1 mm with the defaults.
##
## Defaults are Long Thaw's short-tool limits (24 mm, 1.9 degrees); its double
## axe used 14 mm / 1.0 and its spade 5 mm / 0.18. Measure yours from slices of
## the item against the posed body, per race, at the worst gait.

const STEP_S := 1.0 / 240.0      # integrator step: same feel at 30 and 144 fps
const MAX_STEPS := 24            # longer than 0.1 s of steps is a hitch: drop the rest
const SAMPLE_S := 1.0 / 60.0     # drive resampled at 60 Hz (at 144 fps a naive sampler ran at 48 Hz)
const ACC_TAU_S := 0.05          # low-pass on the finite-difference accelerations
const TELEPORT_M := 1.0          # a marker jump this far resets
const HITCH_S := 0.1             # a frame this long resets

var freq_hz := 3.6                       # translation spring
var pitch_freq_hz := 2.6                 # pitch spring about the grip
var damping := 0.65                      # both springs
var axis_weight := Vector3(0.35, 0.65, 1.0)   # chest axes: across, up, fore-aft
var travel_max_m := 0.024
var pitch_max_rad := deg_to_rad(1.9)

var _rest_basis := Basis.IDENTITY        # the item's fitted rest basis relative to the chest
var _grip := Vector3.ZERO                # grip point in item-local space

var _primed := 0
var _drawn := Transform3D.IDENTITY
var _prev := Transform3D.IDENTITY
var _remainder := 0.0
var _vel := Vector3.ZERO
var _rate := 0.0
var _accel := Vector3.ZERO
var _alpha := 0.0
var _acc_time := 0.0
var _x := Vector3.ZERO
var _v := Vector3.ZERO
var _p := 0.0
var _pv := 0.0


func setup(item_rest: Transform3D, grip_local: Vector3, travel_m := 0.024, pitch_deg := 1.9) -> void:
	_rest_basis = item_rest.basis
	_grip = grip_local
	travel_max_m = travel_m
	pitch_max_rad = deg_to_rad(pitch_deg)
	reset()


func reset() -> void:
	_primed = 0
	_remainder = 0.0
	_acc_time = 0.0
	_vel = Vector3.ZERO
	_rate = 0.0
	_accel = Vector3.ZERO
	_alpha = 0.0
	_x = Vector3.ZERO
	_v = Vector3.ZERO
	_p = 0.0
	_pv = 0.0


## marker: the chest marker's global transform this frame. Returns the offset.
func update(marker: Transform3D, delta: float) -> Transform3D:
	if not marker.origin.is_finite() or not is_finite(delta) or delta <= 0.0:
		return offset()
	if _primed > 0 and (delta > HITCH_S or marker.origin.distance_to(_drawn.origin) > TELEPORT_M):
		reset()
	# Resample the drive at a fixed 60 Hz between drawn frames.
	_remainder += delta
	if _primed == 0 or delta >= SAMPLE_S:
		_sample(marker, maxf(_remainder, 1e-4))
		_remainder = 0.0
	else:
		while _remainder >= SAMPLE_S - 1e-9:
			_remainder -= SAMPLE_S
			_sample(_drawn.interpolate_with(marker, 1.0 - _remainder / delta), SAMPLE_S)
	_drawn = marker
	_integrate(delta)
	return offset()


func offset() -> Transform3D:
	var inv := _rest_basis.inverse()
	var rot := Basis((inv * Vector3.RIGHT).normalized(), _p)
	# Pivot about the grip, so the fist does not move when the item pitches.
	return Transform3D(rot, inv * _x + _grip - rot * _grip)


func _sample(frame: Transform3D, dt: float) -> void:
	if _primed > 0:
		var v := (frame.origin - _prev.origin) / dt
		var turn := _prev.basis.inverse() * frame.basis
		var rate := atan2(turn.y.z, turn.y.y) / dt          # turn rate about the marker's X
		if _primed >= 2:
			var k := 1.0 - exp(-dt / ACC_TAU_S)
			_accel = _accel.lerp((v - _vel) / dt, k)
			_alpha = lerpf(_alpha, (rate - _rate) / dt, k)
		_vel = v
		_rate = rate
	_prev = frame
	_primed = mini(_primed + 1, 3)


func _integrate(delta: float) -> void:
	if _primed < 3:
		return
	_acc_time += delta
	var steps := 0
	var w := TAU * freq_hz
	var wp := TAU * pitch_freq_hz
	# The equilibrium is limited smoothly BEFORE integrating, so a sustained push
	# cannot wind the state up past the limit.
	var target := -(_prev.basis.inverse() * _accel) * axis_weight / (w * w)
	target /= sqrt(1.0 + target.length_squared() / (travel_max_m * travel_max_m))
	var tilt := pitch_max_rad * tanh(-_alpha / (wp * wp * pitch_max_rad))
	# Semi-implicit Euler is stable for (w*h)^2 + 4*zeta*(w*h) < 4 with h = STEP_S:
	# at 3.6 Hz and h = 1/240 s, w*h = 0.094, far inside.
	while _acc_time >= STEP_S and steps < MAX_STEPS:
		_v += (w * w * (target - _x) - 2.0 * damping * w * _v) * STEP_S
		_x += _v * STEP_S
		if _x.length_squared() > travel_max_m * travel_max_m:
			_x = _x.limit_length(travel_max_m)
			_v = _v.slide(_x.normalized())            # slide along the limit, do not push through it
		_pv += (wp * wp * (tilt - _p) - 2.0 * damping * wp * _pv) * STEP_S
		_p += _pv * STEP_S
		if absf(_p) > pitch_max_rad:
			_p = clampf(_p, -pitch_max_rad, pitch_max_rad)
			_pv = 0.0
		_acc_time -= STEP_S
		steps += 1
	if steps == MAX_STEPS:
		_acc_time = 0.0
