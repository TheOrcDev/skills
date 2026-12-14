extends SceneTree
## Headless checks for templates/trail_spring.gd:
##   godot --headless --path <project> -s <this file>
## Prints TRAIL PASS or TRAIL FAIL lines; exits 0 or 1.

var failures: Array[String] = []


func _init() -> void:
	var S = load(get_script().resource_path.get_base_dir().path_join("../templates/trail_spring.gd"))

	# 1. Forward acceleration (+Z in chest space) makes the load lag backward (-Z).
	var s = S.new()
	var off := Transform3D.IDENTITY
	for i in 60:
		off = s.update(Vector3(0, 0, 5.0), 1.0 / 60.0)
	expect_true(off.origin.z < -0.001, "forward acceleration lags the load backward (z=%.4f)" % off.origin.z)

	# 2. Never past the limit, even under absurd input.
	s = S.new()
	for i in 120:
		off = s.update(Vector3(0, 0, 500.0), 1.0 / 60.0)
	expect_true(absf(off.origin.z) <= s.travel_max_m + 1e-6, "travel clamped (%.4f m)" % off.origin.z)
	var pitch := off.basis.get_euler().x
	expect_true(absf(pitch) <= s.pitch_max_rad + 1e-6, "pitch clamped (%.3f deg)" % rad_to_deg(pitch))

	# 3. Not rigid: a gait-like acceleration moves it more than the 1 mm noise floor.
	s = S.new()
	var lo := 1e9
	var hi := -1e9
	for i in 240:
		var t := float(i) / 60.0
		off = s.update(Vector3(0, 0, 4.0 * sin(TAU * 1.4 * t)), 1.0 / 60.0)
		if t > 1.0:                          # ignore the first second
			lo = minf(lo, off.origin.z)
			hi = maxf(hi, off.origin.z)
	expect_true(hi - lo > 0.001, "gait drive moves the load (travel %.2f mm)" % ((hi - lo) * 1000.0))

	# 4. Frame-rate independent: 30 and 144 fps end within 1% of the travel limit.
	var a = S.new()
	var b = S.new()
	var oa := Transform3D.IDENTITY
	var ob := Transform3D.IDENTITY
	for i in 30:
		oa = a.update(Vector3(0, 0, 3.0), 1.0 / 30.0)
	for i in 144:
		ob = b.update(Vector3(0, 0, 3.0), 1.0 / 144.0)
	expect_true(absf(oa.origin.z - ob.origin.z) <= a.travel_max_m * 0.01 + 1e-5,
		"30 vs 144 fps agree (%.5f vs %.5f)" % [oa.origin.z, ob.origin.z])

	# 5. A hitch or a teleport resets instead of integrating; NaN is ignored.
	s = S.new()
	for i in 30:
		s.update(Vector3(0, 0, 5.0), 1.0 / 60.0)
	off = s.update(Vector3(0, 0, 5.0), 0.5)
	expect_true(off.origin.is_zero_approx(), "hitch resets")
	for i in 30:
		s.update(Vector3(0, 0, 5.0), 1.0 / 60.0)
	off = s.update(Vector3(NAN, 0, 0), 1.0 / 60.0)
	expect_true(off.origin.is_finite(), "NaN input ignored")
	off = s.update(Vector3(0, 0, 5.0), 1.0 / 60.0, 3.0)
	expect_true(off.origin.is_zero_approx(), "teleport resets")

	if failures.is_empty():
		print("TRAIL PASS")
		quit(0)
	else:
		for f in failures:
			print("TRAIL FAIL ", f)
		quit(1)


func expect_true(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)
