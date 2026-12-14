extends Node3D
## Example scenario: --qa=smoke. Builds a tiny scene in code, samples 120
## frames, takes a still, and judges the frame-time guard. Copy it for each
## feature's proof: set up the real game path, drive it, measure, check.

func run(qa) -> void:
	qa.step("setup")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2, 6)
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	add_child(box)
	await qa.wait_frames(30)            # warm-up: shader compiles and first uploads are not the steady state

	qa.step("sample")
	qa.start_sampling()
	await qa.wait_frames(120)
	qa.stop_sampling()
	await qa.shot("smoke_box")

	var st: Dictionary = qa._stats(qa.samples)
	qa.check("frames_sampled", st.frame_count >= 120, str(st.frame_count))
	qa.check("no_frame_over_50ms", st.get("over_50ms_count", 1) == 0, "max %s ms" % st.get("max_ms"))
