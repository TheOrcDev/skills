extends SceneTree
## Standalone checks for templates/host_guard.gd. No addon needed:
##   godot --headless --path <project> -s res://tests/test_host_guard.gd
## after copying this skill's tests/ and templates/ folders side by side into any
## Godot 4.7 project (see WORKFLOW.md, section 7).
## Prints "HOSTGUARD PASS" or "HOSTGUARD FAIL ..." lines and exits 0 or 1.

var failures: Array[String] = []


func _init() -> void:
	var G = load(get_script().resource_path.get_base_dir().path_join("../templates/host_guard.gd"))
	var g = G.new()
	var origin := Vector3(0, 10, 0)

	# NaN passes every comparison: it must be refused before any of them.
	expect(g.check_dig(origin, Vector3(NAN, 10, 0), 2.0), "non_finite", "NaN target")
	expect(g.check_dig(Vector3(NAN, 0, 0), origin, 2.0), "non_finite", "NaN player")
	expect(g.check_dig(origin, origin + Vector3.RIGHT, NAN), "non_finite", "NaN radius")
	expect(g.check_dig(origin, origin + Vector3.RIGHT, INF), "non_finite", "INF radius")
	# Reach is judged at the brush's far edge.
	expect(g.check_dig(origin, origin + Vector3(6, 0, 0), 3.0), "out_of_reach_dig", "centre in reach, edge not")
	expect(g.check_dig(origin, origin + Vector3(4, 0, 0), 2.0), "", "honest dig")
	expect(g.check_dig(origin, Vector3(5000, 10, 0), 1.0), "out_of_world", "outside the world")

	# Identity from the transport only.
	g.register_joined(7, 1001)
	expect(g.check_claimed_player(7, 1001), "", "own id")
	expect(g.check_claimed_player(7, 1002), "forged_sender", "other id")
	expect(g.check_claimed_player(9, 1001), "not_joined", "unjoined peer")

	# Rate: burst of 4 digs, the 5th refused; reconnect does not refill.
	var ok := 0
	for i in 5:
		if g.consume_rate(1001, "dig", 100.0):
			ok += 1
	expect_true(ok == 4, "dig burst is 4 (got %d)" % ok)
	g.unregister_peer(7)
	g.register_joined(8, 1001)
	expect_true(not g.consume_rate(1001, "dig", 100.0), "reconnect did not refill the bucket")
	expect_true(g.consume_rate(1001, "dig", 100.5), "refills with time")
	expect_true(not g.consume_rate(1001, "dig", NAN), "NaN clock refused")

	# Rotation matches Node3D: a 2x0.5 footprint turned 90 degrees covers z, not x.
	var c := Vector3.ZERO
	var half := Vector3(2.0, 1.0, 0.5)
	expect_true(g.point_in_footprint(Vector3(0, 0, 1.8), c, PI / 2, half), "rotated footprint covers +z")
	expect_true(not g.point_in_footprint(Vector3(1.8, 0, 0), c, PI / 2, half), "rotated footprint does not cover +x")
	var n := Node3D.new()
	n.rotation.y = deg_to_rad(30)
	var probe := Vector3(1.5, 0, 0.6)
	var local := n.transform.affine_inverse() * probe
	var engine_inside: bool = absf(local.x) <= half.x and absf(local.z) <= half.z
	expect_true(g.point_in_footprint(probe, c, deg_to_rad(30), half) == engine_inside, "matches Node3D at 30 degrees")
	n.free()

	expect(g.check_string("x".repeat(200), 96), "oversize_arg", "oversize string")
	expect_true(g.refusals.get("non_finite", 0) >= 5, "refusals counted by reason")

	if failures.is_empty():
		print("HOSTGUARD PASS")
		quit(0)
	else:
		for f in failures:
			print("HOSTGUARD FAIL ", f)
		quit(1)


func expect(got: String, want: String, what: String) -> void:
	if got != want:
		failures.append("%s: got '%s' want '%s'" % [what, got, want])


func expect_true(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)
