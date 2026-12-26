extends SceneTree

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		_fail("main scene failed to open")
		_finish()
		return

	await process_frame
	await process_frame
	var main := current_scene
	if main == null or main.player == null:
		_fail("main scene did not build the player")
		_finish()
		return

	var master := AudioServer.get_bus_index("Master")
	_expect(master >= 0, "Master audio bus should exist")
	_expect(not AudioServer.is_bus_mute(master), "title screen should keep game audio unmuted")

	await _tap(KEY_ESCAPE)
	_expect(main.state == "title", "Esc on the title screen should leave the title screen alone")
	_expect(not paused, "Esc on the title screen should not pause the tree")
	_expect(not AudioServer.is_bus_mute(master), "Esc on the title screen should not mute game audio")

	await _tap(KEY_SPACE)
	_expect(main.state == "running", "Space should start the run")
	await _wait_until_moving(main)

	var distance_before: float = float(main.run.distance)
	await _tap(KEY_ESCAPE)
	_expect(main.state == "paused", "Esc during a run should pause the game")
	_expect(paused, "Esc during a run should pause the scene tree")
	_expect(AudioServer.is_bus_mute(master), "pause should mute background audio")
	await _wait_seconds(0.35)
	_expect(is_equal_approx(float(main.run.distance), distance_before), "distance should freeze while paused")
	_expect(main.player.playing, "pause should keep the current run alive")
	_expect(AudioServer.is_bus_mute(master), "background audio should stay muted while paused")

	await _tap(KEY_ESCAPE)
	_expect(main.state == "running", "Esc again should resume the run")
	_expect(not paused, "Esc again should unpause the scene tree")
	_expect(not AudioServer.is_bus_mute(master), "resume should unmute background audio")
	await _wait_seconds(0.25)
	_expect(float(main.run.distance) > distance_before + 0.4, "distance should advance again after resume")

	distance_before = float(main.run.distance)
	main.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await process_frame
	_expect(main.state == "paused", "switching away from the game should pause the run")
	_expect(paused, "switching away from the game should pause the scene tree")
	_expect(AudioServer.is_bus_mute(master), "switching away should mute background audio")
	await _wait_seconds(0.35)
	_expect(is_equal_approx(float(main.run.distance), distance_before), "distance should freeze after switching away")

	main.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	_expect(main.state == "paused", "coming back should stay paused until the player resumes")
	_expect(paused, "coming back should keep the scene tree paused")

	await _tap(KEY_SPACE)
	_expect(main.state == "running", "Space should resume a paused run")
	_expect(not paused, "Space should unpause the scene tree")
	_expect(not AudioServer.is_bus_mute(master), "resuming after switching away should unmute background audio")

	_finish()


func _wait_until_moving(main: Node) -> void:
	for _i in 30:
		await physics_frame
		if float(main.run.distance) > 0.2:
			return
	_fail("run did not start moving")


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _tap(code: Key) -> void:
	Input.parse_input_event(_key(code, true))
	Input.flush_buffered_events()
	Input.parse_input_event(_key(code, false))
	Input.flush_buffered_events()
	await process_frame
	await process_frame


func _key(code: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.pressed = pressed
	event.keycode = code
	event.physical_keycode = code
	return event


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("PAUSE_TESTS_PASSED")
		quit(0)
	else:
		print("PAUSE_TESTS_FAILED ", failures)
		quit(1)
