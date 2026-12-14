extends SceneTree
## Headless checks for templates/protection_volumes.gd. Copy this skill's tests/ and
## templates/ folders side by side into any Godot 4.7 project, then:
##   godot --headless --path <project> -s res://tests/test_protection_volumes.gd
## Prints PROTECTION PASS or PROTECTION FAIL lines; exits 0 or 1.

var failures: Array[String] = []


func _init() -> void:
	var P = load(get_script().resource_path.get_base_dir().path_join("../templates/protection_volumes.gd"))
	var p = P.new()
	# A 6 x 8 house, 6 m tall, turned 30 degrees.
	var rot := deg_to_rad(30.0)
	p.add("house", Vector3(10, 0, 10), rot, 3.0, 6.0, 4.0)

	# Points along the house's own long axis, computed with Node3D, the engine's convention.
	var n := Node3D.new()
	n.position = Vector3(10, 0, 10)
	n.rotation.y = rot
	var end_inside := n.transform * Vector3(0, 1, 3.5)       # inside the far end
	var beside_end := n.transform * Vector3(0, 1, 7.0)       # 3 m past the end
	# A corner point placed with the MIRRORED rotation: a hand-written rotation by -a
	# protects it; the real box (engine convention) misses it by more than the reach.
	var mirror := Vector3(10, 1, 10) + Basis(Vector3.UP, -rot) * Vector3(-2.8, 0, 3.8)
	var true_local := n.transform.affine_inverse() * mirror
	expect_true(absf(true_local.x) - 3.0 > 1.2 or absf(true_local.z) - 4.0 > 1.2, "probe design: the mirror point is really outside")
	n.free()

	expect(p.blocking(end_inside, 0.5), "house", "dig inside the rotated end is refused")
	expect(p.blocking(beside_end, 1.5), "", "dig 3 m past the end, radius 1.5 + band 1.0, is allowed")
	expect(p.blocking(beside_end, 2.2), "house", "radius + edit band reaching the box is refused")
	expect(p.blocking(mirror, 0.2), "", "the mirror-image point is not protected")
	expect(p.blocking(Vector3(10, -1.2, 10), 0.1), "house", "under the floor is protected")
	expect(p.blocking(Vector3(10, -4.0, 10), 0.5), "", "well below the protected depth is allowed")
	expect(p.blocking(Vector3(NAN, 0, 0), 1.0), "non_finite", "NaN is refused")
	expect(p.blocking(Vector3(10, 1, 10), INF), "non_finite", "INF radius is refused")

	# Sorted ids: the same box refuses on every peer.
	p.add("b_shed", Vector3(10, 0, 10), 0.0, 1.0, 2.0, 1.0)
	p.add("a_shed", Vector3(10, 0, 10), 0.0, 1.0, 2.0, 1.0)
	expect(p.blocking(Vector3(10, 1, 10), 0.1), "a_shed", "first id in sorted order")

	if failures.is_empty():
		print("PROTECTION PASS")
		quit(0)
	else:
		for f in failures:
			print("PROTECTION FAIL ", f)
		quit(1)


func expect(got: String, want: String, what: String) -> void:
	if got != want:
		failures.append("%s: got '%s' want '%s'" % [what, got, want])


func expect_true(cond: bool, what: String) -> void:
	if not cond:
		failures.append(what)
