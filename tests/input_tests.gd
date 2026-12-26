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

	_expect(main.state == "title", "game should open on the title screen")
	await _tap(KEY_Q)
	_expect(main.state == "title", "Q on the title screen should not start the run")
	await _tap(KEY_W)
	_expect(main.state == "title", "W on the title screen should not start the run")

	await _tap(KEY_SPACE)
	_expect(main.state == "running", "Space should start the run")
	_expect(main.player.playing, "starting should put the player into the run")

	await _wait_until_grounded(main)
	_expect(main.player.is_on_floor(), "player should be grounded before the jump check")

	var grounded_y: float = main.player.global_position.y
	await _tap(KEY_W)
	await physics_frame
	await physics_frame
	var jumped_with_w: bool = main.player.velocity.y > 1.0 or main.player.global_position.y > grounded_y + 0.08
	_expect(jumped_with_w, "W should jump while running on the ground")

	await _wait_until_grounded(main)
	grounded_y = main.player.global_position.y
	await _tap(KEY_SPACE)
	await physics_frame
	await physics_frame
	var jumped_with_space: bool = main.player.velocity.y > 1.0 or main.player.global_position.y > grounded_y + 0.08
	_expect(jumped_with_space, "Space should still jump while running on the ground")

	_finish()


func _wait_until_grounded(main: Node) -> void:
	for _i in 45:
		await physics_frame
		if main.player.is_on_floor() and main.player.velocity.y <= 0.1 and not main.player.sliding:
			await physics_frame
			return


func _tap(code: Key) -> void:
	# Press and release before the next physics tick so is_action_just_pressed stays visible.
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
	if code < 128:
		event.unicode = code
	return event


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	print("FAIL ", message)


func _finish() -> void:
	if failures == 0:
		print("INPUT_TESTS_PASSED")
		quit(0)
	else:
		print("INPUT_TESTS_FAILED ", failures)
		quit(1)
