extends SceneTree

const TARGET_FPS := 90.0

var failures := 0


func _init() -> void:
	_hide_window()
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("LARGE_WINDOW_FPS_TESTS_SKIPPED headless renderer cannot measure frame rate")
		quit(0)
		return

	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	_hide_window()

	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		_fail("main scene failed to open")
		_finish()
		return

	await process_frame
	await process_frame
	_hide_window()
	await create_timer(2.4).timeout

	var screen := 1 if DisplayServer.get_screen_count() > 1 else 0
	var screen_size := DisplayServer.screen_get_size(screen)
	DisplayServer.window_set_size(Vector2i(mini(3200, screen_size.x - 80), mini(1800, screen_size.y - 140)))
	_hide_window()
	await create_timer(0.6).timeout
	_hide_window()

	var win := DisplayServer.window_get_size()
	print("LARGE window ", win, " pos ", DisplayServer.window_get_position(), " scale3d ", root.scaling_3d_scale, " lod ", root.mesh_lod_threshold, " mode ", root.scaling_3d_mode)
	_expect(win.x >= 2800 and win.y >= 1600, "large window should reach near-fullscreen pixels, got %s" % win)
	_expect(root.scaling_3d_scale >= 0.48, "large window should keep 3D resolution high enough to stay sharp, got %.3f" % root.scaling_3d_scale)
	_expect(root.mesh_lod_threshold <= 7.5, "large window should not simplify meshes more aggressively, lod %.1f" % root.mesh_lod_threshold)
	_expect(_window_on_side_screen(), "large window should stay on the side display, pos %s" % DisplayServer.window_get_position())

	var title_fps := await _measure(160)
	print("LARGE title ", snappedf(title_fps, 0.1), " scale3d ", snappedf(root.scaling_3d_scale, 0.001))
	_expect(title_fps >= TARGET_FPS, "large-window title should hold about %.0f FPS, got %.1f" % [TARGET_FPS, title_fps])

	var main := current_scene
	if main and main.has_method("_begin_run"):
		main._begin_run()
	await create_timer(2.0).timeout
	_resume_if_needed(main)

	var run_fps := await _measure(200)
	print("LARGE run ", snappedf(run_fps, 0.1), " scale3d ", snappedf(root.scaling_3d_scale, 0.001), " state ", str(main.get("state")) if main else "?")
	_expect(run_fps >= TARGET_FPS, "large-window run should hold about %.0f FPS, got %.1f" % [TARGET_FPS, run_fps])
	_finish()


func _hide_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if DisplayServer.get_screen_count() > 1:
		DisplayServer.window_set_current_screen(1)
		var origin := DisplayServer.screen_get_position(1)
		DisplayServer.window_set_position(origin + Vector2i(40, 60))
	else:
		DisplayServer.window_set_position(Vector2i(-20000, -20000))


func _window_on_side_screen() -> bool:
	if DisplayServer.get_screen_count() < 2:
		return true
	var origin := DisplayServer.screen_get_position(1)
	var screen_size := DisplayServer.screen_get_size(1)
	var pos := DisplayServer.window_get_position()
	var win := DisplayServer.window_get_size()
	return pos.x >= origin.x and pos.y >= origin.y and pos.x + win.x <= origin.x + screen_size.x and pos.y + win.y <= origin.y + screen_size.y


func _resume_if_needed(main: Node) -> void:
	if main and main.get("state") == "paused" and main.has_method("_resume_run"):
		main._resume_run()


func _measure(frames: int) -> float:
	for i in 16:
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
		print("LARGE_WINDOW_FPS_TESTS_PASSED")
		quit(0)
	else:
		print("LARGE_WINDOW_FPS_TESTS_FAILED ", failures)
		quit(1)
