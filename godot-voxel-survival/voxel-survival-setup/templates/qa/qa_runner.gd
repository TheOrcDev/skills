extends Node
## QA runner: add as an autoload named "QA". Does nothing unless the game was
## started with --qa=<scenario> (after `--` on the command line), so it costs
## nothing in a shipped build.
##
## Each scenario is res://qa/scenarios/<name>.gd, a Node3D script with
##   func run(qa) -> void        (await-able; drive the game, call qa.* below)
## Lanes add scenario files without touching this shared one.
##
## Proof rule: a scenario's numbers only count from the EXPORTED RELEASE build
## in a real-GPU window. The runner refuses the editor binary and software
## rasterisers unless --qa-smoke is given (a headless "does it load" check that
## never counts as proof).
##
## Output (in --qa-out=<absolute dir>, default user://qa/<scenario>):
##   frame_times.csv   one frame time in ms per row, sampled between start_sampling/stop_sampling
##   metrics.json      frame stats + every qa.metric() + checks + adapter + build kind
##   *.png             qa.shot(name)
## Stdout: "QA PASS <check>" / "QA FAIL <check> <detail>" lines, then
## "QA RESULT PASS" or "QA RESULT FAIL <n>"; exit code 0 or 1 (2 = could not run).

var cfg := {}
var checks: Array[Dictionary] = []
var metrics := {}
var samples: PackedFloat64Array = PackedFloat64Array()
var _sampling := false
var _out := ""


func _ready() -> void:
	cfg = _parse(OS.get_cmdline_user_args())
	if cfg.scenario == "":
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	var adapter := RenderingServer.get_video_adapter_name()
	var software := adapter == "" or adapter.to_lower().contains("llvmpipe") \
		or adapter.to_lower().contains("lavapipe") or adapter.to_lower().contains("swiftshader")
	if not cfg.smoke:
		if OS.has_feature("editor"):
			return _abort("refusing to prove anything in the editor binary; export a release build")
		if software or DisplayServer.get_name() == "headless":
			return _abort("refusing a software or headless renderer (%s); captures need the real GPU" % adapter)
	_out = cfg.out if cfg.out != "" else ProjectSettings.globalize_path("user://qa/%s" % cfg.scenario)
	DirAccess.make_dir_recursive_absolute(_out)
	metrics["adapter"] = adapter
	metrics["renderer"] = ProjectSettings.get_setting("rendering/renderer/rendering_method", "")
	metrics["debug_build"] = OS.is_debug_build()
	metrics["smoke_only"] = cfg.smoke
	var path := "res://qa/scenarios/%s.gd" % cfg.scenario
	if not ResourceLoader.exists(path):
		return _abort("no scenario at " + path)
	var node := Node3D.new()
	node.name = "QA_" + cfg.scenario
	node.set_script(load(path))
	get_tree().root.add_child.call_deferred(node)
	await node.ready
	var timer := get_tree().create_timer(cfg.timeout)
	timer.timeout.connect(func(): _finish("timed out after %ss at %s" % [cfg.timeout, metrics.get("step", "start")]))
	await node.run(self)
	_finish("")


func _process(delta: float) -> void:
	if _sampling:
		samples.append(delta * 1000.0)


# --- API for scenarios -------------------------------------------------------

func step(name: String) -> void:
	metrics["step"] = name
	print("QA AT ", name)


func start_sampling() -> void:
	samples.clear()
	_sampling = true


func stop_sampling() -> void:
	_sampling = false


func metric(key: String, value) -> void:
	metrics[key] = value


func check(name: String, ok: bool, detail := "") -> bool:
	checks.append({"name": name, "ok": ok, "detail": detail})
	print("QA %s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	return ok


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("QA SKIP shot ", name, " (headless smoke: nothing is drawn)")
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))


func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func wait_seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


# --- internals ---------------------------------------------------------------

func _finish(error: String) -> void:
	if error != "":
		check("scenario", false, error)
	var f := FileAccess.open(_out.path_join("frame_times.csv"), FileAccess.WRITE)
	f.store_line("frame_ms")
	for v in samples:
		f.store_line("%.3f" % v)
	f.close()
	metrics["frames"] = _stats(samples)
	metrics["checks"] = checks
	var m := FileAccess.open(_out.path_join("metrics.json"), FileAccess.WRITE)
	m.store_string(JSON.stringify(metrics, "  "))
	m.close()
	var failed := checks.filter(func(c): return not c.ok).size()
	print("QA RESULT ", "PASS" if failed == 0 else "FAIL %d" % failed)
	get_tree().quit(0 if failed == 0 else 1)


func _abort(why: String) -> void:
	printerr("QA CANNOT RUN ", why)
	get_tree().quit(2)


func _stats(s: PackedFloat64Array) -> Dictionary:
	if s.is_empty():
		return {"frame_count": 0}
	var a := Array(s)
	a.sort()
	var n := a.size()
	var p := func(q: float) -> float: return a[clampi(int(round(q * (n - 1))), 0, n - 1)]
	return {
		"frame_count": n,
		"p50_ms": snappedf(p.call(0.5), 0.001),
		"p99_ms": snappedf(p.call(0.99), 0.001),
		"max_ms": snappedf(a[n - 1], 0.001),
		"over_50ms_count": a.filter(func(v): return v > 50.0).size(),
	}


func _parse(args: PackedStringArray) -> Dictionary:
	var c := {"scenario": "", "out": "", "timeout": 300.0, "smoke": false}
	for a in args:
		if a.begins_with("--qa="):
			c.scenario = a.substr(5)
		elif a.begins_with("--qa-out="):
			c.out = a.substr(9)
		elif a.begins_with("--qa-timeout="):
			c.timeout = float(a.substr(13))
		elif a == "--qa-smoke":
			c.smoke = true
	return c
