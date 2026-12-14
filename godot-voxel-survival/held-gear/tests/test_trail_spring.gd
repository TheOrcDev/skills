extends SceneTree
## Headless checks for templates/trail_spring.gd. Copy this skill's tests/ and
## templates/ folders side by side into any Godot project, then:
##   godot --headless --path <project> -s res://tests/test_trail_spring.gd
## Prints TRAIL PASS or TRAIL FAIL lines; exits 0 or 1.

var failures: Array[String] = []
var S


func _init() -> void:
	S = load(get_script().resource_path.get_base_dir().path_join("../templates/trail_spring.gd"))

	# 1. Forward acceleration (-Z in Godot) lags the item backward (+Z), about 9.1 mm at 5 m/s^2.
	var off := drive_linear(5.0, 60.0, 2.0)
	expect_true(off.origin.z > 0.0085 and off.origin.z < 0.0097, "5 m/s^2 forward lags %.2f mm backward (want ~9.1)" % (off.origin.z * 1000.0))

	# 2. Never past the travel limit, and no wind-up: after a huge push stops, it comes back.
	var t = S.new()
	var m := Transform3D.IDENTITY
	var v := 0.0
	var worst := 0.0
	for i in 120:
		v += 400.0 / 60.0
		m.origin.z -= v / 60.0
		off = t.update(m, 1.0 / 60.0)
		worst = maxf(worst, off.origin.length())
	expect_true(worst <= t.travel_max_m + 1e-6, "travel clamped (worst %.2f mm)" % (worst * 1000.0))
	for i in 120:
		m.origin.z -= v / 60.0                       # constant velocity now: no acceleration
		off = t.update(m, 1.0 / 60.0)
	expect_true(off.origin.length() < 0.002, "returns after the push (%.2f mm left)" % (off.origin.length() * 1000.0))

	# 3. Pitch comes from angular acceleration about X, is clamped, and pivots about the grip.
	t = S.new()
	t.setup(Transform3D.IDENTITY, Vector3(0, -0.3, 0))
	m = Transform3D.IDENTITY
	var rate := 0.0
	var max_pitch := 0.0
	for i in 60:
		rate += 30.0 / 60.0                          # 30 rad/s^2 about X
		m.basis = m.basis * Basis(Vector3.RIGHT, rate / 60.0)
		off = t.update(m, 1.0 / 60.0)
		max_pitch = maxf(max_pitch, absf(off.basis.get_euler().x))
	expect_true(max_pitch > deg_to_rad(0.5), "angular acceleration pitches the item (%.2f deg)" % rad_to_deg(max_pitch))
	expect_true(max_pitch <= t.pitch_max_rad + 1e-6, "pitch clamped (%.3f deg)" % rad_to_deg(max_pitch))
	var grip_moved: Vector3 = off * Vector3(0, -0.3, 0) - Vector3(0, -0.3, 0)
	expect_true(grip_moved.length() < 1e-5, "pitch pivots about the grip (grip moved %.4f mm)" % (grip_moved.length() * 1000.0))

	# 4. Gait-like drive is not rigid (Long Thaw's floor: 1 mm travel).
	t = S.new()
	m = Transform3D.IDENTITY
	var lo := 1e9
	var hi := -1e9
	for i in 240:
		var time := float(i) / 60.0
		m.origin.z = -3.0 * time + 0.05 * sin(TAU * 1.4 * time)   # running, with a surge each step
		off = t.update(m, 1.0 / 60.0)
		if time > 1.0:
			lo = minf(lo, off.origin.z)
			hi = maxf(hi, off.origin.z)
	expect_true(hi - lo > 0.001, "gait drive moves the item (travel %.2f mm)" % ((hi - lo) * 1000.0))

	# 5. Frame-rate independent: 30 and 144 fps end within 5% of each other.
	var a := drive_linear(3.0, 30.0, 1.5)
	var b := drive_linear(3.0, 144.0, 1.5)
	expect_true(absf(a.origin.z - b.origin.z) <= 0.05 * absf(b.origin.z) + 1e-5,
		"30 vs 144 fps agree (%.3f vs %.3f mm)" % [a.origin.z * 1000.0, b.origin.z * 1000.0])

	# 6. A hitch or a teleport resets; NaN is ignored.
	t = S.new()
	m = Transform3D.IDENTITY
	v = 0.0
	for i in 60:
		v += 5.0 / 60.0
		m.origin.z -= v / 60.0
		t.update(m, 1.0 / 60.0)
	off = t.update(m, 0.5)
	expect_true(off.origin.is_zero_approx(), "hitch resets")
	off = t.update(Transform3D(Basis.IDENTITY, Vector3(NAN, 0, 0)), 1.0 / 60.0)
	expect_true(off.origin.is_finite(), "NaN input ignored")
	off = t.update(Transform3D(Basis.IDENTITY, m.origin + Vector3(5, 0, 0)), 1.0 / 60.0)
	expect_true(off.origin.is_zero_approx(), "teleport resets")

	if failures.is_empty():
		print("TRAIL PASS")
		quit(0)
	else:
		for f in failures:
			print("TRAIL FAIL ", f)
		quit(1)


## Constant forward (-Z) acceleration of `a` m/s^2 for `secs` at `fps`.
func drive_linear(a: float, fps: float, secs: float) -> Transform3D:
	var t = S.new()
	var m := Transform3D.IDENTITY
	var v := 0.0
	var off := Transform3D.IDENTITY
	for i in int(secs * fps):
		v += a / fps
		m.origin.z -= v / fps
		off = t.update(m, 1.0 / fps)
	return off


func expect_true(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)
