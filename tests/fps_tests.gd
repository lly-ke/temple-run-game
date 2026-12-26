extends SceneTree

const TARGET_FPS := 150.0

var failures := 0


func _init() -> void:
	_park_window()
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("FPS_TESTS_SKIPPED headless renderer cannot measure frame rate")
		quit(0)
		return

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	_park_window()

	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		_fail("main scene failed to open")
		_finish()
		return

	await process_frame
	await process_frame
	_park_window()
	await create_timer(3.0).timeout

	var title_fps := await _measure(180)
	print("FPS title ", snappedf(title_fps, 0.1), " vsync ", DisplayServer.window_get_vsync_mode(), " lod ", root.mesh_lod_threshold)
	_expect(title_fps >= TARGET_FPS, "title screen should hold about %.0f FPS, got %.1f" % [TARGET_FPS, title_fps])

	var main := current_scene
	if main and main.has_method("_begin_run"):
		main._begin_run()
	await create_timer(2.2).timeout
	if main and main.get("state") == "paused" and main.has_method("_resume_run"):
		main._resume_run()

	var run_fps := await _measure(240)
	print("FPS run ", snappedf(run_fps, 0.1), " vsync ", DisplayServer.window_get_vsync_mode(), " lod ", root.mesh_lod_threshold)
	_expect(run_fps >= TARGET_FPS, "running should hold about %.0f FPS, got %.1f" % [TARGET_FPS, run_fps])
	_finish()


func _park_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if DisplayServer.get_screen_count() > 1:
		DisplayServer.window_set_current_screen(1)
		var origin := DisplayServer.screen_get_position(1)
		DisplayServer.window_set_position(origin + Vector2i(48, 72))
	else:
		DisplayServer.window_set_position(Vector2i(-20000, -20000))


func _measure(frames: int) -> float:
	for i in 20:
		await process_frame
	var sum := 0.0
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		sum += float(now - last) / 1000.0
		last = now
	return 1000.0 / (sum / float(frames))


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _finish() -> void:
	if failures == 0:
		print("FPS_TESTS_PASSED")
		quit(0)
	else:
		print("FPS_TESTS_FAILED ", failures)
		quit(1)
